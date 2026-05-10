using System;

namespace Wasmtime
{
    
    /// Represents caller information for a function.
    public struct Caller
    {
        private readonly void* handle;
        internal readonly StoreContext context;
		public Store Store { get; private set mut; }

        /// Gets the user-defined data from the Store. 
        public Object GetData() => Store.GetData();

        /// Replaces the user-defined data in the Store.
        public void SetData(Object data) => Store.SetData(data);
		
		/// Gets or sets the fuel available for WebAssembly code to consume while executing.
		/// For this property to work, fuel consumption must be enabled via <see cref="Config.WithFuelConsumption(bool)"/>.
		/// WebAssembly execution will automatically consume fuel but if so desired the embedder can also consume fuel manually
		/// to account for relative costs of host functions, for example.
		public uint64 Fuel
		{
		    get => context.GetFuel();
		    set => context.SetFuel(value);
		}

        public this(void* handle)
        {
            this.handle = handle;
            this.context = .(wasmtime_caller_context(handle));
            this.Store = context.Store;
        }
        
		/*
        /// Gets a Span from an exported memory of the caller by the given name.
        /// name - The name of the exported memory.
        /// address - The zero-based address of the start of the span.
        /// length - The length of the span.
        /// result - The Span of memory (if the function returns true)
        /// Returns true if the exported memory is found or false if a memory of the requested name is not exported.
        /// The span may become invalid if the memory grows.
        /// This may happen if the memory is explicitly requested to grow or
        /// grows as a result of WebAssembly execution.
        /// Therefore, the returned span should not be used after calling the grow method or
        /// after calling into WebAssembly code.
        /// Note that WebAssembly always uses little endian as byte order. On platforms 
        /// that use big endian, you will need to convert numeric values accordingly.
        public bool TryGetMemorySpan<T>(string name, long address, int length, out Span<T> result)
        {
            using var nameBytes = name.ToUTF8(stackalloc byte[Math.Min(64, name.Length * 2)]);

            
            {
                fixed (byte* ptr = nameBytes.Span)
                {
                    if (!wasmtime_caller_export_get(handle, ptr, (UIntPtr)nameBytes.Length, out var item))
                    {
                        result = default;
                        return false;
                    }

                    if (item.kind != ExternKind.Memory)
                    {
                        item.Dispose();
                        result = default;
                        return false;
                    }

                    result = Memory.GetSpan<T>(context, item.of.memory, address, length);
                    return true;
                }
            }
        }

        /// Gets an exported memory of the caller by the given name.
        /// name - The name of the exported memory.
        /// Returns the exported memory if found or null if a memory of the requested name is not exported.
        public Memory? GetMemory(StringView name)
        {
            if (!wasmtime_caller_export_get(handle, name.Ptr, (.)name.Length, let item))
            {
            	return null;
            }

            if (item not case .Memory)
            {
                item.Dispose();
            	return null;
            }

            return store.GetCachedExtern(item.of.memory);
        }

        
        /// Gets an exported function of the caller by the given name.
        /// name - The name of the exported function.
        /// Returns the exported function if found or null if a function of the requested name is not exported.
        public Function? GetFunction(string name)
        {
                using var bytes = name.ToUTF8(stackalloc byte[Math.Min(64, name.Length * 2)]);

                fixed (byte* ptr = bytes.Span)
                {
                    if (!wasmtime_caller_export_get(handle, ptr, (UIntPtr)bytes.Length, out var item))
                    {
                        return null;
                    }

                    if (item.kind != ExternKind.Func)
                    {
                        item.Dispose();
                        return null;
                    }

                    return store.GetCachedExtern(item.of.func);
                }
        }
		*/

        [Import(Engine.dll), CLink] static extern bool wasmtime_caller_export_get(void* caller, char8* name, uint len, out Extern item);
        [Import(Engine.dll), CLink] static extern void* wasmtime_caller_context(void* caller);
    }
}