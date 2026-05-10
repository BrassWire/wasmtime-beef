namespace Wasmtime;
using System;

/// Represents the Wasmtime linker that can be used to define imports
/// and instantiate WebAssembly modules.
public class Linker
{
	private const int StackallocThreshold = 256;
	private readonly void* handle ~ wasmtime_linker_delete(_);

	/// Constructs a new linker from the given engine.
	public this(Engine engine)
	{
		handle = wasmtime_linker_new(engine.handle);
	}

	/// Configures whether or not the linker allows later definitions to shadow previous definitions.
	public bool AllowShadowing
	{
		set => wasmtime_linker_allow_shadowing(handle, value);
	}
	
	public Result<void, IErr> Define(StringView module, StringView name, Wasmtime.CoreFunc item) {
		return Define(module, name, item.[Friend]store.[Friend]contextHandle, .Func(item.[Friend]func));
	}

	public Result<void, IErr> Define(StringView module, StringView name, Global item) {
		return Define(module, name, item.[Friend]store.[Friend]contextHandle, .Global(item.[Friend]global));
	}

	/*
	public Result<void, IError> Define(StringView module, StringView name, Memory item) {
		return Define(module, name, item.[Friend]store.[Friend]contextHandle, .Memory(item.[Friend]memory));
	}

	public Result<void, IError> Define(StringView module, StringView name, Table item) {
		return Define(module, name, item.[Friend]store.[Friend]contextHandle, .Table(item.[Friend]table));
	}
	*/

	private Result<void, IErr> Define(StringView module, StringView name, void* storeContext, Extern item)
	{
		Error.Try!(wasmtime_linker_define(handle, storeContext, module.Ptr, (.)module.Length, name.Ptr, (.)name.Length, item));
		return .Ok;
	}

	/// Defines WASI functions in the linker.
	/// When WASI functions are defined in the linker, a store must be configured with a WASI
	/// configuration.
	public Result<void, IErr> DefineWasi()
	{
		Error.Try!(wasmtime_linker_define_wasi(handle));
		return .Ok;
	}

	/// Defines an instance with the specified name in the linker.
	public Result<void, IErr> DefineInstance(Store store, String name, Instance instance)
	{
		Error.Try!(wasmtime_linker_define_instance(handle, store.Context.handle, name.Ptr, (.)name.Length, instance.[Friend]instance));
		return .Ok;
	}

	/// Instantiates a module with imports from items defined in the linker.
	public Result<Instance, IErr> Instantiate(Store store, CoreModule module)
	{
		Error.Try!(wasmtime_linker_instantiate(handle, store.Context.handle, module.handle, let instance, let trap));
		Trap.Try!(trap);
		return new Instance(store, instance);
	}

	/// Defines automatic instantiations of a module in this linker.
	public Result<void, IErr> DefineModule(Store store, CoreModule module)
	{
		Error.Try!(wasmtime_linker_module(handle, store.Context.handle, module.Name.Ptr, (.)module.Name.Length, module.handle));
		return .Ok;
	}
	
	/// Gets the "default" function export for a module with the given name defined in the linker.
	public Result<Wasmtime.CoreFunc, IErr> GetDefaultFunction(Store store, String name)
	{
		Error.Try!(wasmtime_linker_get_default(handle, store.Context.handle, name.Ptr, (uint)name.Length, let func));
		return store.[Friend]getCachedExtern(func);
	}

	/// Gets an exported function from the linker.
	/// store - The store of the function.
	/// module - The module of the exported function.
	/// name - The name of the exported function.
	/// Returns the function if a function of that name was exported or null if not.
	public Wasmtime.CoreFunc GetFunction(Store store, String module, String name)
	{
		var context = store.Context;
		if (!TryGetExtern(context, module, name, let ext) || ext.Kind != .Func)
		{
			return null;
		}

		return store.[Friend]getCachedExtern(ext.Of.Func);
	}
	
	//todo
	/*

	/// Gets an exported table from the linker.
	/// store - The store of the table.
	/// module - The module of the exported table.
	/// name - The name of the exported table.
	/// Returns the table if a table of that name was exported or null if not.
	public Table? GetTable(Store store, String module, String name)
	{
		var context = store.Context;
		if (!TryGetExtern(context, module, name, out var ext) || ext.kind != ExternKind.Table)
		{
			return null;
		}

		return new Table(store, ext.of.table);
	}

	/// Gets an exported memory from the linker.
	/// store - The store of the memory.
	/// module - The module of the exported memory.
	/// name - The name of the exported memory.
	/// Returns the memory if a memory of that name was exported or null if not.
	public Memory? GetMemory(Store store, String module, String name)
	{
		var context = store.Context;
		if (!TryGetExtern(context, module, name, out var ext) || ext.kind != ExternKind.Memory)
		{
			return null;
		}

		return store.GetCachedExtern(ext.of.memory);
	}

	/// Gets an exported global from the linker.
	/// store - The store of the global.
	/// module - The module of the exported global.
	/// name - The name of the exported global.
	/// Returns the global if a global of that name was exported or null if not.
	public Global? GetGlobal(Store store, String module, String name)
	{
		var context = store.Context;
		if (!TryGetExtern(context, module, name, out var ext) || ext.kind != ExternKind.Global)
		{
			return null;
		}

		return new Global(store, ext.of.global);
	}

	/// Defines an function in the linker given an untyped callback.
	/// Functions defined with this method are store-independent.
	/// module - The module name of the function.
	/// name - The name of the function.
	/// callback - The callback for when the function is invoked.
	/// parameterKinds - The function parameter kinds.
	/// resultKinds - The function result kinds.
	public Result<void, IError> DefineFunction(String module, String name, Function.UntypedCallbackDelegate callback, Span<ValueKind> parameterKinds, Span<ValueKind> resultKinds)
	{
		// Copy the lists to ensure they are not modified.
		parameterKinds = parameterKinds.ToArray();
		resultKinds = resultKinds.ToArray();
		Function.WasmtimeFuncCallback func = (env, callerPtr, args, nargs, results, nresults) => Function.InvokeUntypedCallback(callback, callerPtr, args, (int)nargs, results, (int)nresults, resultKinds);

		var funcType = Function.CreateFunctionType(parameterKinds, resultKinds);
		defer Function.wasm_functype_delete(funcType);

		Err.Handle!(wasmtime_linker_define_func(handle, module.Ptr, (.)module.Length, name.Ptr, (.)name.Length, funcType, func, func, null));
		return .Ok;
	}
	*/

	private bool TryGetExtern(StoreContext context, String module, String name, out Extern ext) => wasmtime_linker_get(handle, context.handle, module.Ptr, (.)module.Length, name.Ptr, (.)name.Length, out ext);

	[Import(Engine.dll), CLink] static extern void* wasmtime_linker_new(void* engine);
	[Import(Engine.dll), CLink] static extern void wasmtime_linker_delete(void* linker);
	[Import(Engine.dll), CLink] static extern void wasmtime_linker_allow_shadowing(void* linker, bool allow);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_linker_define(void* linker, void* context, char8* module, uint moduleLen, char8* name, uint nameLen, in Extern item);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_linker_define_wasi(void* linker);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_linker_define_instance(void* linker, void* context, char8* name, uint len, in ExternInstance instance);
	//[Import(Engine.dll), CLink] static extern void* wasmtime_linker_define_func(void* linker, char8* module, uint moduleLen, char8* name, uint nameLen, void* type, Wasmtime.Function.WasmtimeFuncCallback callback, void* data, function void(void*) finalizer);
	//[Import(Engine.dll), CLink] static extern void* wasmtime_linker_define_func_unchecked(void* linker, char8* module, uint moduleLen, char8* name, uint nameLen, void* type, Wasmtime.Function.WasmtimeFuncUncheckedCallback callback, void* data, Function.Finalizer? finalizer);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_linker_instantiate(void* linker, void* context, void* module, out ExternInstance instance, out Trap.Handle trap);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_linker_module(void* linker, void* context, char8* name, uint len, void* module);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_linker_get_default(void* linker, void* context, char8* name, uint len, out ExternFunc func);
	[Import(Engine.dll), CLink] static extern bool wasmtime_linker_get(void* linker, void* context, char8* module, uint moduleLen, char8* name, uint nameLen, out Extern func);
}
