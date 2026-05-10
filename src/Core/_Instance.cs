namespace Wasmtime;
using System;
using System.Text;

public class Instance
{
	private readonly Store _store;
	private ExternInstance instance;

	public this(Store store, ExternInstance instance)
	{
		this._store = store;
		this.instance = instance;
	}

	//todo
	/*
	public this(Store store, Module module, params Object[] imports) {

	}
	*/

	//!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! omitted

	/// Creates a new WebAssembly instance.
	/// store - The store to create the instance in.
	/// module - The module to create the instance for.
	/// imports - The imports for the instance.
	public static Result<Self, IErr> New(Store store, CoreModule module, params Span<IExternal> imports)
	{
		return New(store, module.handle, params imports);
	}

	/// Creates a new WebAssembly instance.
	/// store - The store to create the instance in.
	/// module - The module to create the instance for.
	/// imports - The imports for the instance.
	public static Result<Self, IErr> New(Store store, Component component, params Span<IExternal> imports) //todo not sure I can reuse it for components
	{
		return New(store, component.handle, params imports);
	}

	/// Creates a new WebAssembly instance.
	/// store - The store to create the instance in.
	/// module - The module to create the instance for.
	/// imports - The imports for the instance.
	private static Result<Self, IErr> New(Store store, void* module, params Span<IExternal> imports)
	{
		let externs = scope Extern[imports.Length];
		for (let i < imports.Length)
			externs[i] = imports[i].AsExtern();

		Error.Try!(wasmtime_instance_new(store.Context.handle, module, externs.Ptr, (.)imports.Length, let handle, let trap));
		Trap.Try!(trap);
		return new Self(store, handle);
	}
	
	public Wasmtime.CoreFunc GetFunction(String name)
	{
	    if (tryGetExtern(_store.Context, name, let ext) && ext.Kind case .Func)
	        return _store.[Friend]getCachedExtern(ext.Of.Func);
	    return null; 
	}

	/*
	public Wasmtime.Table GetTable(String name)
	{
	    if (TryGetExtern(_store.Context, name, let ext) && ext.Kind case .Table)
	        return _store.GetCachedExtern(ext.Raw.Table);
	    return null;
	}
	
	public Wasmtime.Memory GetMemory(String name)
	{
	    if (TryGetExtern(_store.Context, name, let ext) && ext.Kind case .Memory)
	        return _store.GetCachedExtern(ext.Raw.Memory);
	    return null;
	}

	*/

	private bool tryGetExtern(StoreContext context, StringView name, out Extern ext) => wasmtime_instance_export_get(context.handle, this.instance, name.Ptr, (.)name.Length, out ext);

	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_instance_new(void* context, void* module, Extern* imports, uint nimports, out ExternInstance instance, out Trap.Handle trap);
	[Import(Engine.dll), CLink] static extern bool wasmtime_instance_export_get(void* context, in ExternInstance instance, char8* name, uint len, out Extern ext);
	[Import(Engine.dll), CLink] static extern bool wasmtime_instance_export_nth(void* context, in ExternInstance instance, uint index, out char8* name, out uint len, out Extern ext);
}
