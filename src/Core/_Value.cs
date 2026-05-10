namespace Wasmtime;
using System;
using System.Numerics;

[CRepr, Packed]
public struct CoreValue
{
	public Kind Kind;
	private Union raw;

	/// NOP for value types
	public void Release(Store store) => wasmtime_val_unroot(store.Context.handle, this);

	public static Self operator implicit(int32 v) => . { Kind = .i32, raw = . { i32 = v } };
	public static Self operator implicit(int64 v) => . { Kind = .i64, raw = . { i64 = v } };
	public static Self operator implicit(float v) => . { Kind = .f32, raw = . { f32 = v } };
	public static Self operator implicit(double v) => . { Kind = .f64, raw = . { f64 = v } };
	public static Self operator implicit(v128 v) => . { Kind = .v128, raw = . { v128 = v } };

	public int32? AsI32 => Kind == .i32 ? raw.i32 : null;

	public static Result<Self> FromVariant(Store store, Kind kind, Variant o)
	{
		var value = CoreValue();
		value.Kind = kind;
		switch (kind)
		{
		case .i32: value.raw.i32 = o.Get<int32>();
		case .i64: value.raw.i64 = o.Get<int64>();
		case .f32: value.raw.f32 = o.Get<float>();
		case .f64: value.raw.f64 = o.Get<double>();
		case .v128: value.raw.v128 = o.Get<v128>();
		case .FuncRef:
			var o;
			let f = o.Get<Wasmtime.CoreFunc>();
			value.raw.ExternFunc = f == null ? default : f.[Friend]func;
		case .ExternRef:
			var o;
			let ptr = o.DataPtr;
			if (ptr != null && !wasmtime_externref_new(store.Context.handle, ptr, null, ref value.raw.ExternRef))
			{
				return .Err;
			}
		default:
			ThrowUnimplemented();
		}
		return value;
	}

	public Variant ToVariant(Store store)
	{
		switch (Kind)
		{
		case .i32: return .Create(raw.i32);
		case .i64: return .Create(raw.i64);
		case .f32: return .Create(raw.f32);
		case .f64: return .Create(raw.f64);
		case .v128: return .Create(raw.v128);
		case .FuncRef: return .Create(store.[Friend]getCachedExtern(raw.ExternFunc), false);
		case .ExternRef: return resolveExternRef(store);
		default:
			ThrowUnimplemented();
		}
	}

	private Variant resolveExternRef(Store store)
	{
		if (!raw.ExternRef.IsNull() && (let data = wasmtime_externref_data(store.Context.handle, raw.ExternRef))) {
			return .CreateFromBoxed(Internal.UnsafeCastToObject(data));
		}
		return .Create<Object>(null, false);
	}

	[Union]
	public struct Union
	{
		public int32 i32;
		public int64 i64;
		public float f32;
		public double f64;
		public v128 v128;
		public ExternFunc ExternFunc;
		public ExternRef ExternRef;
		public AnyRef AnyRef;
	}

	[CRepr, Union]
	public struct Raw //todo
	{
		public int32 i32;
		public int64 i64;
		public float f32;
		public double f64;
		public v128 v128;
		public void* FuncRef;
		public uint32 ExternRef;
		public uint32 AnyRef;
		
		public static Self operator implicit(int32 v) => . { i32 = v };
		public static Self operator implicit(int64 v) => . { i64 = v };
		public static Self operator implicit(float v) => . { f32 = v };
		public static Self operator implicit(double v) => . { f64 = v };
		public static Self operator implicit(v128 v) => . { v128 = v };
	}

	[CRepr]
	public enum Kind : int
	{
		case i32;
		case i64;
		case f32;
		case f64;
		case v128;
		case FuncRef;
		case ExternRef;
		case AnyRef;

		public static Self FromValtype(uint8* ptr)
			=> (.)wasm_valtype_kind(ptr);

		public uint8* ToNewValtype()
		{
			switch (this) {
			case .i32,.i64,.f32,.f64,.v128: return wasm_valtype_new((uint8)this);
			case .ExternRef: return wasm_valtype_new(128);
			case .FuncRef: return wasm_valtype_new(129);
			default: ThrowUnimplemented();
			}
		}

		public bool IsAssignableFrom(Type type)
		{
			switch (this) {
			case i32: return type == typeof(int32);
			case i64: return type == typeof(int64);
			case f32: return type == typeof(float);
			case f64: return type == typeof(double);
			case v128: return type == typeof(v128);
			case FuncRef: return type == typeof(Wasmtime.CoreFunc);
			case ExternRef: return !type.IsValueType;
			default: ThrowUnimplemented();
			}
		}

		[Import(Engine.dll), CLink] static extern uint8 wasm_valtype_kind(uint8* valueType);
		[Import(Engine.dll), CLink] static extern uint8* wasm_valtype_new(uint8 valueType);
	}

	[Import(Engine.dll), CLink] static extern void wasmtime_val_unroot(void* context, in CoreValue val);
	[Import(Engine.dll), CLink] static extern bool wasmtime_externref_new(void* context, void* data, function void(void*) finalizer, ref ExternRef @out);
	[Import(Engine.dll), CLink] static extern void wasmtime_externref_unroot(void* context, in ExternRef externref);
	[Import(Engine.dll), CLink] static extern void wasmtime_externref_from_raw(void* context, uint raw, out ExternRef @out);
	[Import(Engine.dll), CLink] static extern uint wasmtime_externref_to_raw(void* context, in ExternRef externref);
	[Import(Engine.dll), CLink] static extern void* wasmtime_externref_data(void* context, in ExternRef externref);
}

[CRepr, WasmtimeArray("wasm_valtype_vec", "void*")]
public struct CoreValtypeList
{
}

[CRepr]
struct AnyRef
{
	public uint64 store;
	private uint32 __private1;
	private uint32 __private2;

	public bool IsNull() => store == 0;
}

[CRepr]
struct ExternRef
{
	public uint64 store;
	private uint32 __private1;
	private uint32 __private2;

	public bool IsNull() => store == 0;
}
