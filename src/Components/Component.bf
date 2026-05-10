namespace Wasmtime;
using System;

/// WebAssembly component (alternative to modules)
public class Component
{
	public void* handle ~ wasmtime_component_delete(_);
	public String Name;

	public this() {}

	private void init(void* handle, StringView name)
	{
		this.handle = handle;
		this.Name = new .(name);

		//wasmtime_module_imports(handle, let imports);
		//defer imports.Dispose();
		//todo

		//wasmtime_module_exports(handle, let exports);
		//defer exports.Dispose();
		//todo
	}

	public Result<void, Error> FromWAT(Engine engine, StringView name, StringView text)
	{
		Try!(Convert.Wat2Wasm(text, let wasm));
		defer delete wasm;
		return FromWASM(engine, name, wasm);
	}

	public Result<void, Error> FromWASM(Engine engine, StringView name, Span<uint8> bytes)
	{
		Error.Try!(wasmtime_component_new(engine.handle, bytes.Ptr, (.)bytes.Length, let handle));
		init(handle, name);
		return .Ok;
	}

	public Result<void, Error> FromDeserialized(Engine engine, StringView name, Span<uint8> precompiled) {
		Error.Try!(wasmtime_component_deserialize(engine.handle, precompiled.Ptr, (.)precompiled.Length, let handle));
		init(handle, name);
		return .Ok;
	}

	public Result<void, Error> FromDeserializedFile(Engine engine, StringView name, StringView filePath) {
		Error.Try!(wasmtime_component_deserialize_file(engine.handle, scope String(filePath).CStr(), let handle));
		init(handle, name);
		return .Ok;
	}

	public Result<Bytes, Error> Serialize() {
		Error.Try!(wasmtime_component_serialize(handle, let bytes));
		return bytes;
	}

	public Result<ExportIndex> GetExportIndex(StringView name, ExportIndex index) {
		let i = wasmtime_component_get_export_index(handle, index, name.Ptr, name.Length);
		if (i != null) {
			return .Ok(i);
		}
	}
	
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_new(void* engine, uint8* bytes, uint size, out void* handle);
	[Import(Engine.dll), CLink] static extern void wasmtime_component_delete(void* handle);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_serialize(void* component, out Bytes);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_deserialize(void* engine, uint8* bytes, uint size, out void* handle);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_deserialize_file(void* engine, char8* path, out void* handle);
	[Import(Engine.dll), CLink] static extern ExportIndex* wasmtime_component_get_export_index(void* component, in ExportIndex index, char8* name, int);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_component_export_index_delete(void* index);

	public class Instance
	{

	}

	public struct ExportIndex;
}


