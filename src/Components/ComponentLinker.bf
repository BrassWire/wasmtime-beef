namespace Wasmtime;
using System;

public class ComponentLinker
{
	public void* handle ~ wasmtime_component_linker_delete(_);
	[Import(Engine.dll), CLink] static extern void wasmtime_component_linker_delete(void* linker);

	public this(Engine engine) { handle = wasmtime_component_linker_new(engine.handle); }
	[Import(Engine.dll), CLink] static extern void* wasmtime_component_linker_new(void* engine);
	
	public void AddWasip2() => wasmtime_component_linker_add_wasip2(handle);
	[Import(Engine.dll), CLink] static extern void* wasmtime_component_linker_add_wasip2(void* linker);
	
	public void DefineRoot(delegate void(InstanceBuilder) f) {
		let builder = wasmtime_component_linker_root(handle);
		f(builder);
		((IDisposable)builder).Dispose();
	}
	[Import(Engine.dll), CLink] static extern InstanceBuilder wasmtime_component_linker_root(void* linker);

	public Result<void, Error> Instantiate(Store store, Component component) { Error.Try!(wasmtime_component_linker_instantiate(handle, store.Context, component.handle, let v)); return .Ok(v); }
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_linker_instantiate(void* linker, StoreContext context, void* component, out InstanceBuilder instance_out);

	/// Helper for modifying linker data. There can be only one builder at a time.
	[CRepr, Packed]
	public struct InstanceBuilder: IDisposable {
		private void* ptr;
		
		public Result<void, Error> DefineInstance(StringView name, delegate void(InstanceBuilder) f) {
			Error.Try!(wasmtime_component_linker_instance_add_instance(this, name.Ptr, name.Length, let builder));
			f(builder);
			((IDisposable)builder).Dispose();
			return .Ok;
		}
		[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_linker_instance_add_instance(InstanceBuilder linker_instance, char8* name, int name_len, out InstanceBuilder linker_instance_out);

		public Result<void, Error> DefineCoreModule(StringView name, CoreModule module) { Error.Try!(wasmtime_component_linker_instance_add_module(this, name.Ptr, name.Length, module.handle)); return .Ok; }
		[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_linker_instance_add_module(InstanceBuilder linker_instance, char8* name, int name_len, void* module);

		//todo
		public Result<void, IErr> AddBasicFunc(StringView name, BasicFunc cb) {
			Error.Try!(wasmtime_component_linker_instance_add_func(
				ptr,
				name.Ptr,
				name.Length,
				(data, context, args, args_len, res, res_len) => ((BasicFunc)Internal.UnsafeCastToObject(data)).Invoke(.(args, args_len), .(res, res_len), context),
				Internal.UnsafeCastToPtr(cb),
				(data) => { delete (BasicFunc)Internal.UnsafeCastToObject(data); }
			));
			return .Ok;
		}
		[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_linker_instance_add_func(void* instance, char8* name, int name_len, NativeCallback callback, void* data, function void(void*) finalizer);

		void IDisposable.Dispose() => wasmtime_component_linker_instance_delete(this);
		[Import(Engine.dll), CLink] static extern void wasmtime_component_linker_instance_delete(InstanceBuilder linker_instance);
	}

	typealias NativeCallback = function void(void* userdata, StoreContext* context, Value* args, int args_len, Value* res, int res_len);
	typealias BasicFunc = delegate void(Span<Value> args, Span<Value> res, StoreContext* context);
}