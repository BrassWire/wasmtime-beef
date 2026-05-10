namespace Wasmtime;
using System;
using System.Collections;

/// Represents a Wasmtime function.
public class CoreFunc //: IExternal
{
	private readonly Store store;
	private readonly ExternFunc func;

	/// Creates an function given an untyped callback.
	/// store - The store to create the function in.
	/// callback - The callback for when the function is invoked.
	/// parameterKinds - The function parameter kinds.
	/// resultKinds - The function result kinds.
	public static Self NewCoreFromCallback(Store store, Wasmtime.CoreValtypeList argKinds, Wasmtime.CoreValtypeList resultKinds, UntypedCallback callback)
	{
		let env = new WasmFuncCallbackEnv(callback, argKinds);
		WasmtimeFuncCallback func = (_env, callerPtr, args, nargs, results, nresults) =>
			invokeUntypedCallback(*((WasmFuncCallbackEnv*)_env), .(callerPtr), .(args, (.)nargs), .(results, (.)nresults));

		var argKinds;// = argKinds.Clone();
		var resultKinds;// = resultKinds.Clone();
		let funcType = wasm_functype_new(ref argKinds, ref resultKinds); //fixme should I not dispose?
		//defer wasm_functype_delete(funcType); //fixme
		wasmtime_func_new(store.Context.handle, funcType, func, env, (_env) => {
			let env = ((WasmFuncCallbackEnv*)_env);
			delete env.callback;
			delete env;
		}, let externFunc);
		return new Wasmtime.CoreFunc(store, externFunc, argKinds, resultKinds);
	}

	/// The types of the parameters of the WebAssembly function.
	public CoreValtypeList Parameters ~ _.Dispose();

	/// The types of the results of the WebAssembly function.
	public CoreValtypeList Results ~ _.Dispose();

	public Result<void, IErr> Invoke(Span<CoreValue> arguments, Span<CoreValue> results)
	{
		Error.Try!(wasmtime_func_call(store.Context.handle, func, arguments.Ptr, arguments.Length, results.Ptr, results.Length, let trap));
		Trap.Try!(trap);
		return .Ok;
	}
	
	/// Invokes the Wasmtime function. Assumes arguments are the correct type and the span has the correct size.
	/// Buffer needs to be first populated with arguments. Calling function will overwrite them with call results.
	public Result<void, IErr> InvokeUnchecked(Span<CoreValue.Raw> buffer, StoreContext storeContext)
	{
		Error.Try!(wasmtime_func_call_unchecked(storeContext.handle, func, buffer.Ptr, buffer.Length, let trap));
		Trap.Try!(trap);
		return .Ok;
	}

	/*
	/// Invokes the Wasmtime function.
	/// arguments - The arguments to pass to the function, wrapped in `ValueBox`
	///   Returns null if the function has no return value.
	///   Returns the value if the function returns a single value.
	///   Returns an array of values if the function returns more than one value.
	public object? Invoke(ReadOnlySpan<ValueBox> arguments)
	{
		if (IsNull)
		{
			throw new InvalidOperationException("Cannot invoke a null function reference.");
		}

		if (arguments.Length != Parameters.Count)
		{
			throw new WasmtimeException($"Argument mismatch when invoking function: requires {Parameters.Count} but was given {arguments.Length}.");
		}

		// Convert arguments (ValueBox) into a form wasm can consume (Value)
		Span<Value> args = stackalloc Value[Parameters.Count];
		for (var i = 0; i < arguments.Length; ++i)
		{
                try
			{
				args[i] = arguments[i].ToValue(store, Parameters[i]);
			}
                catch
			{
				// Clean-up the previous values in case an exception occured (e.g. when
				// `wasmtime_externref_new` failed).
				for (int releaseIndex = 0; releaseIndex < i; releaseIndex++)
				{
					args[releaseIndex].Release(store);
				}

				throw;
			}
		}

            try
		{
			// Make some space to store the return results
			Span<Value> resultsSpan = stackalloc Value[Results.Count];

			var trap = Invoke(args, resultsSpan);
			if (trap != IntPtr.Zero)
			{
				throw TrapException.FromOwnedTrap(trap);
			}

			if (Results.Count == 0)
			{
				return null;
			}

                try
			{
				if (Results.Count == 1)
				{
					return resultsSpan[0].ToObject(store);
				}

				var ret = new object?[Results.Count];
				for (int i = 0; i < Results.Count; ++i)
				{
					ret[i] = resultsSpan[i].ToObject(store);
				}

				return ret;
			}
                finally
			{
				for (int i = 0; i < Results.Count; ++i)
				{
					resultsSpan[i].Release(store);
				}
			}
		}
            finally
		{
			for (int i = 0; i < arguments.Length; ++i)
			{
				args[i].Release(store);
			}
		}
	}





	Extern IExternal.AsExtern()
	{
		return new Extern
			(
			kind = ExternKind.Func,
			of = new ExternUnion(func = this.func)
			);
	}

	Store? IExternal.Store => store;
	*/

	public this(Store store, ExternFunc func)
	{
		this.store = store;
		this.func = func;

		var type = wasmtime_func_type(store.Context.handle, this.func);
		//defer wasm_functype_delete(type); //fixme

		let v = wasm_functype_params(type);
		this.Parameters = *v;
		this.Results = *wasm_functype_results(type);
	}

	public this(Store store, ExternFunc func, CoreValtypeList parameters, CoreValtypeList results)
	{
		this.store = store;
		this.func = func;
		this.Parameters = parameters;
		this.Results = results;
	}

	private static void* invokeUntypedCallback(WasmFuncCallbackEnv env, Caller caller, Span<CoreValue> args, Span<CoreValue> results)
	{
		env.callback(caller, args, results);
		return null;
	}

	[Import(Engine.dll), CLink] static extern void wasmtime_func_new(void* context, void* type, WasmtimeFuncCallback callback, void* env, function void(void*) finalizer, out ExternFunc func);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_func_call(void* context, in ExternFunc, CoreValue*, int, CoreValue*, int, out Trap.Handle);
	[Import(Engine.dll), CLink] static extern void* wasmtime_func_type(void* context, in ExternFunc func);
	[Import(Engine.dll), CLink] static extern void wasmtime_func_from_raw(void* context, void* raw, out ExternFunc func);
	[Import(Engine.dll), CLink] static extern void* wasmtime_func_to_raw(void* context, in ExternFunc func);
	[Import(Engine.dll), CLink] static extern void* wasm_functype_new(ref CoreValtypeList parameters, ref CoreValtypeList results);
	[Import(Engine.dll), CLink] static extern CoreValtypeList* wasm_functype_params(void* type);
	[Import(Engine.dll), CLink] static extern CoreValtypeList* wasm_functype_results(void* type);
	[Import(Engine.dll), CLink] static extern void wasm_functype_delete(void* functype);
	[Import(Engine.dll), CLink] static extern void* wasmtime_trap_new(uint8* bytes, uint len);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_func_call_unchecked(void* context, in ExternFunc, CoreValue.Raw*, int, out Trap.Handle);

	// Component externs
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_func_call(ExternFunc* func, void* context, Value* args, int args_size, Value* results, int results_size);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_func_post_return(ExternFunc* func, void* context);

	/// Encapsulates an untyped callback that receives arguments and can set results via a span of <see cref="ValueBox"/>.
	/// caller - The caller.
	/// arguments - The function arguments.
	/// results - The function results. These must be set (using the correct type) before returning, except when the method throws (in which case they are ignored).
	public delegate void UntypedCallback(Caller caller, Span<CoreValue> arguments, Span<CoreValue> results);
	function void* WasmtimeFuncCallback(void* env, void* caller, CoreValue* args, uint nargs, CoreValue* results, uint nresults);
	struct WasmFuncCallbackEnv: this(UntypedCallback callback, Wasmtime.CoreValtypeList resultKinds);

}
