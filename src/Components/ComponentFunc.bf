namespace Wasmtime;
using System;

class ComponentFunc
{
	private readonly Store store;
	private readonly ExternFunc func;

	public Result<void, Error> InvokeStart(Span<Value> args, Span<Value> results) {
		Error.Try!(wasmtime_component_func_call(func, store.Context.handle, args.Ptr, args.Length, results.Ptr, results.Length));
		return .Ok;
	}

	public Result<void, Error> InvokeEnd() {
		Error.Try!(wasmtime_component_func_post_return(func, store.Context.handle));
		return .Ok;
	}

	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_func_call(in ExternFunc, void* context, Value*, int, Value*, int);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_func_post_return(in ExternFunc, void* context);
}