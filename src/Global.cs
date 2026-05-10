namespace Wasmtime;
using System;

/// Represents a WebAssembly global value.
public class Global : IExternal
{
	public CoreValue.Kind Kind { get; private set; }
	public Mutability Mutability { get; private set; }
	private Store store;
	private ExternGlobal global;
	private Object _accessor;

	/// Creates a new WebAssembly global value.
	public static Result<Self, IErr> New(Store store, CoreValue value, Mutability mutability)
	{
		let self = new Self();
		self.store = store;
		self.Kind = value.Kind;
		self.Mutability = mutability;

		let globalType = wasm_globaltype_new(self.Kind.ToNewValtype(), mutability);
		defer wasm_globaltype_delete(globalType);

		if (globalType == null)
			return .Err(new FailedValidation(new $"Failed to create global type, invalid ValueKind or Mutability"));

		Error.Try!(wasmtime_global_new(store.Context.handle, globalType, value, out self.global));
		return self;
	}

	public CoreValue GetValue()
	{
		wasmtime_global_get(store.Context.handle, this.global, let v);
		return v;
	}

	public Result<void> SetValue(CoreValue value)
	{
		if (Mutability != .Mutable)
			return .Err;

		wasmtime_global_set(store.Context.handle, this.global, value);
		return .Ok;
	}

	Extern IExternal.AsExtern() => .Global(global);
	Store? IExternal.Store => store;

	private this() { }

	internal this(Store store, ExternGlobal global)
	{
		this.global = global;
		this.store = store;

		let type = wasmtime_global_type(store.Context.handle, this.global);
		this.Kind = CoreValue.Kind.FromValtype((.)wasm_globaltype_content(type)); //fixme не нужна точка
		this.Mutability = (.)wasm_globaltype_mutability(type);
	}

	[Import(Engine.dll), CLink] static extern void wasmtime_global_get(void* context, in ExternGlobal global, out CoreValue val);
	[Import(Engine.dll), CLink] static extern void wasmtime_global_set(void* context, in ExternGlobal global, in CoreValue val);
	[Import(Engine.dll), CLink] static extern void wasm_globaltype_delete(void* type);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_global_new(void* context, void* type, in CoreValue val, out ExternGlobal global);
	[Import(Engine.dll), CLink] static extern void* wasmtime_global_type(void* context, in ExternGlobal global);
	[Import(Engine.dll), CLink] static extern void* wasm_globaltype_new(void* valueType, Mutability mutability);
	[Import(Engine.dll), CLink] static extern void* wasm_globaltype_content(void* type);
	[Import(Engine.dll), CLink] static extern Mutability wasm_globaltype_mutability(void* type);

	/// Represents the mutability of a WebAssembly global value.
	[CRepr]
	public enum Mutability : uint8
	{
		Immutable,
		Mutable
	}

	//todo figure out if I will ever need this
	/*
	/// A typed accessor for a WebAssembly global value.
	public class Accessor<T> : IExternal
	{
		private readonly Global _global;
		private readonly Store _store;

		internal this(Global global, Store store)
		{
			_global = global;
			_store = store;
		}

		public Mutability Mutability => _global.Mutability;
			
		public Variant GetValue()
		{
			var context = _store.Context;
			wasmtime_global_get(context.handle, _global.global, let v);
			defer v.Release(_store);
			return .Create(v);
		}

		public Result<void> SetValue(T value)
		{
			if (Mutability != .Mutable)
				return .Err;

			var v = . _converter.Box(value).ToValue(_store, _global.Kind);
			defer v.Release(_store);
			var context = _store.Context;
			wasmtime_global_set(context.handle, _global.global, v);
			return .Ok;
		}

		Extern IExternal.AsExtern() => ((IExternal)_global).AsExtern();
		Store? IExternal.Store => _store;
	}
	*/
}
