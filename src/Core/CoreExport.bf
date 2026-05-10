namespace Wasmtime;
using System;
using System.Collections;

    internal struct ExportTypeArray : IDisposable
    {
        public uint size;
        public void** data;

        public void Dispose()
        {
            wasm_exporttype_vec_delete(this);
        }

        public Export[] NewArray()
        {
            if (size == 0)
                return new Export[0];

            var exports = new Export[(int)this.size];
            for (let i < (int)this.size)
            {
                var exportType = this.data[i];
                var externType = wasm_exporttype_type(exportType);
                switch ((WasmExternKind)wasm_externtype_kind(externType))
                {
                    case WasmExternKind.Func:   exports[i] = new FunctionExport(exportType, externType);
                    case WasmExternKind.Global: exports[i] = new GlobalExport(exportType, externType);
                    case WasmExternKind.Table:  exports[i] = new TableExport(exportType, externType);
                    case WasmExternKind.Memory: exports[i] = new MemoryExport(exportType, externType);
                    default: throw new NotSupportedException("Unsupported export extern type.");
                }
            }

            return exports;
        }

            public static extern void wasm_exporttype_vec_delete(in ExportTypeArray vec);
            public static extern byte wasm_externtype_kind(IntPtr valueType);
            public static extern IntPtr wasm_exporttype_type(IntPtr exportType);
    }

    
    /// Represents an export of a WebAssembly module or instance.
    
    public abstract class Export
    {
		public string Name { get; private set; }

        internal Export(IntPtr exportType)
        {
            unsafe
            {
                var name = wasm_exporttype_name(exportType);
                if (name->size == 0)
                {
                    Name = String.Empty;
                }
                else
                {
                    Name = Extensions.PtrToStringUTF8((IntPtr)name->data, checked((int)name->size));
                }
            }
        }


        public override string ToString()
        {
            return Name;
        }

		public static extern ByteArray* wasm_exporttype_name(IntPtr type);
    }

    
    /// Represents a function exported from a WebAssembly module or instance.
    public class FunctionExport : Export
    {
        internal FunctionExport(IntPtr exportType, IntPtr externType) : base(exportType)
        {
                var type = wasm_externtype_as_functype_const(externType);
                if (type == IntPtr.Zero)
                {
                    throw new InvalidOperationException();
                }

                Parameters = (*Function.wasm_functype_params(type)).ToArray();
                Results = (*Function.wasm_functype_results(type)).ToArray();
        }
        
        /// The parameter of the exported WebAssembly function.
        public IReadOnlyList<ValueKind> Parameters { get; private set; }
        
        /// The results of the exported WebAssembly function.
        public IReadOnlyList<ValueKind> Results { get; private set; }

        internal static class Native
        {
            [DllImport(Engine.LibraryName)]
            public static extern IntPtr wasm_externtype_as_functype_const(IntPtr type);
        }
    }

    
    /// Represents a global variable exported from a WebAssembly module or instance.
    public class GlobalExport : Export
    {
        internal GlobalExport(IntPtr exportType, IntPtr externType) : base(exportType)
        {
            var type = wasm_externtype_as_globaltype_const(externType);
            if (type == IntPtr.Zero)
                throw new InvalidOperationException();
            Kind = ValueType.ToKind(Global.wasm_globaltype_content(type));
            Mutability = new Mutability(Global.wasm_globaltype_mutability(type));
        }
        
        /// The kind of value for the global variable.
        public ValueKind Kind { get; private set; }
        
        /// Gets the mutability of the global.
        public Mutability Mutability { get; private set; }

		public static extern IntPtr wasm_externtype_as_globaltype_const(IntPtr type);
    }

    
    /// Represents a memory exported from a WebAssembly module or instance.
    
    public class MemoryExport : Export
    {
        internal MemoryExport(IntPtr exportType, IntPtr externType) : base(exportType)
        {
            var type = wasm_externtype_as_memorytype_const(externType);
            if (type == IntPtr.Zero)
            {
                throw new InvalidOperationException();
            }

            Minimum = (long)Memory.wasmtime_memorytype_minimum(type);

            if (Memory.wasmtime_memorytype_maximum(type, out ulong max))
                Maximum = (long)max;

            Is64Bit = Memory.wasmtime_memorytype_is64(type);
        }

        /// Minimum memory size (in WebAssembly page units).
        public long Minimum { get; }
        
        /// Optional maximum memory size (in WebAssembly page units).
        public long? Maximum { get; }

        /// Whether this type of memory is 64-bit.
        public bool Is64Bit { get; }

		public static extern IntPtr wasm_externtype_as_memorytype_const(IntPtr type);
    }

    /// Represents a table exported from a WebAssembly module or instance.
    public class TableExport : Export
    {
        internal this(void* exportType, void* externType) : base(exportType)
        {
            var type = wasm_externtype_as_tabletype_const(externType);
            if (type == null)
                throw new InvalidOperationException();

            Kind = ValueType.ToKind(Table.[Friend]wasm_tabletype_element(type));

            var limits = Table.wasm_tabletype_limits(type);
            Minimum = limits->min;
            Maximum = limits->max;
        }
        
        /// The value kind of the table.
        public Value.Kind Kind { get; private set; }

        /// The minimum number of elements in the table.
        public uint Minimum { get; private set; }

        /// The maximum number of elements in the table.
        public uint Maximum { get; private set; }
		
		public static extern IntPtr wasm_externtype_as_tabletype_const(IntPtr type);
    }
