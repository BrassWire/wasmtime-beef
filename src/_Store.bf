namespace Wasmtime;
using System;
using System.Collections;

struct StoreContext : this(void* handle)
{
	public void GC() => wasmtime_context_gc(handle);

	public Store Store => (.)Internal.UnsafeCastToObject(wasmtime_context_get_data(handle));

	public Result<uint64, IErr> GetFuel()
	{
		Error.Try!(wasmtime_context_get_fuel(handle, let fuel));
		return .Ok(fuel);
	}

	public Result<void, IErr> SetFuel(uint64 fuel)
	{
		Error.Try!(wasmtime_context_set_fuel(handle, fuel));
		return .Ok;
	}

	public Result<void, IErr> SetWasiConfiguration(WasiConfiguration config)
	{
		Error.Try!(wasmtime_context_set_wasi(handle, config.[Friend]Build()));
		return .Ok;
	}

	/// Configures the relative deadline at which point WebAssembly code will trap.
	public void SetEpochDeadline(uint64 deadline) => wasmtime_context_set_epoch_deadline(handle, deadline);

	[Import(Engine.dll), CLink] static extern void wasmtime_context_gc(void* handle);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_context_set_fuel(void* handle, uint64 fuel);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_context_get_fuel(void* handle, out uint64 fuel);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_context_set_wasi(void* handle, void* config);
	[Import(Engine.dll), CLink] static extern void wasmtime_context_set_epoch_deadline(void* handle, uint64 ticksBeyondCurrent);
	[Import(Engine.dll), CLink] static extern void* wasmtime_context_get_data(void* handle);
}

/// Represents a Wasmtime store.
/// A Wasmtime store may be sent between threads but cannot be used from more than one thread
/// simultaneously.
public class Store
{
	//todo dispose handle
	private readonly void* contextHandle;
	private readonly void* handle ~ wasmtime_store_delete(_);
	private Object data;
	// The caches below use the external struct type as key type. These structs contain
	// __private fields, but these are not interpreted and merely used for value comparison.
	private readonly Dictionary<Wasmtime.ExternFunc, Wasmtime.CoreFunc> _externFunctionCache = new .() ~ DeleteDictionaryAndValues!(_); //todo deletion

	public this(Engine engine) : this(engine, null) { }

	/// Constructs a new store with the given context data.
	/// engine - The engine to use for the store.
	/// data - The data to initialize the store with; this can later be accessed with the GetData function.
	public this(Engine engine, Object data)
	{
		handle = wasmtime_store_new(engine.handle, Internal.UnsafeCastToPtr(this.data = data), null);
		contextHandle = wasmtime_store_context(handle);
	}

	/// Gets or sets the fuel available for WebAssembly code to consume while executing.
	/// For this property to work fuel consumption must be enabled via Config.WithFuelConsumption().
	/// WebAssembly execution will automatically consume fuel but if so desired the embedder can also consume fuel manually
	/// to account for relative costs of host functions, for example.
	public uint64 Fuel
	{
		get => Context.GetFuel();
		set => Context.SetFuel(value);
	}

	/// Gets the context of the store.
	/// Note: Generally, you must keep the <see cref="Store"/> alive (by using
	/// <see cref="GC.KeepAlive(object)"/>) until the <see cref="StoreContext"/> is no longer
	/// used, to prevent the the <see cref="Handle"/> finalizer from prematurely deleting the
	/// store handle in the GC finalizer thread while the <see cref="StoreContext"/> is still
	/// in use.
	public StoreContext Context => .(contextHandle);

	/// Limit the resources that this store may consume. Note that the limits are only used to limit the creation/growth of resources in the future,
	/// this does not retroactively attempt to apply limits to the store.
	/// memorySize - the maximum number of bytes a linear memory can grow to. Growing a linear memory beyond this limit will fail.
	/// Pass in a null value to use the default value (unlimited)
	/// tableElements - the maximum number of elements in a table. Growing a table beyond this limit will fail.
	/// Pass in a null value to use the default value (unlimited)
	/// instances - the maximum number of instances that can be created for a Store. Module instantiation will fail if this limit is exceeded.
	/// Pass in a null value to use the default value (10000)
	/// tables - the maximum number of tables that can be created for a Store. Module instantiation will fail if this limit is exceeded.
	/// Pass in a null value to use the default value (10000)
	/// memories - the maximum number of linear memories that can be created for a Store. Instantiation will fail with an error if this limit is exceeded.
	/// Pass in a null value to use the default value (10000)
	public void SetLimits(int64? memorySize = null, int32? tableElements = null, int64? instances = null, int64? tables = null, int64? memories = null)
	{
		wasmtime_store_limiter(handle, memorySize ?? -1, tableElements ?? -1, instances ?? -1, tables ?? -1, memories ?? -1);
	}

	/// Perform garbage collection within the given store.
	public void GC() => Context.GC();

	/// Configures WASI within the store.
	public void SetWasiConfiguration(WasiConfiguration config) => Context.SetWasiConfiguration(config);

	/// Configures the relative deadline at which point WebAssembly code will trap.
	public void SetEpochDeadline(uint64 ticksBeyondCurrent) => Context.SetEpochDeadline(ticksBeyondCurrent);

	/// Retrieves the data stored in the Store context
	public Object GetData() => data;

	/// Replaces the data stored in the Store context
	public void SetData(Object data) => this.data = data;

	private Wasmtime.CoreFunc getCachedExtern(ExternFunc @extern)
	{
		if (!_externFunctionCache.TryGetValue(@extern, var func))
		{
			func = new Wasmtime.CoreFunc(this, @extern);
			_externFunctionCache.Add(@extern, func);
		}

		return func;
	}

	/*
	private readonly Dictionary<Wasmtime.ExternMemory, Memory> _externMemoryCache = new .() ~ delete _;
	private readonly Dictionary<Wasmtime.ExternGlobal, Global> _externGlobalCache = new .() ~ delete _;

	internal Wasmtime.Memory GetCachedExtern(ExternMemory @extern)
	{
		if (!_externMemoryCache.TryGetValue(@extern, out var mem))
		{
			mem = new Memory(this, @extern);
			mem = _externMemoryCache.GetOrAdd(@extern, mem);
		}

		return mem;
	}

	internal Wasmtime.Global GetCachedExtern(ExternGlobal @extern)
	{
		if (!_externGlobalCache.TryGetValue(@extern, out var global))
		{
			global = new Global(this, @extern);
			global = _externGlobalCache.GetOrAdd(@extern, global);
		}

		return global;
	}*/
	

	[Import(Engine.dll), CLink] static extern void* wasmtime_store_new(void* engine, void* data, function void(void*) finalizer);
	[Import(Engine.dll), CLink] static extern void* wasmtime_store_context(void* store);
	[Import(Engine.dll), CLink] static extern void wasmtime_store_delete(void* store);
	[Import(Engine.dll), CLink] static extern void wasmtime_store_limiter(void* store, int64 memory_size, int64 table_elements, int64 instances, int64 tables, int64 memories);
}
