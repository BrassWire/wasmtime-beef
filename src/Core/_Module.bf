namespace Wasmtime;
using System;
using System.Collections;



interface IExternal
{
	Extern AsExtern();
	Store? Store { get; }
}

public class CoreModule
{
	//public Import[] Imports;
	//public Export[] Exports;
	public void* handle;
	public String Name ~ delete _;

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

	public Result<void, IErr> FromWAT(Engine engine, StringView name, StringView text)
	{
		Try!(Convert.Wat2Wasm(text, let bytes));
		defer delete bytes;
		return FromWASM(engine, name, bytes);
	}

	public Result<void, IErr> FromWASM(Engine engine, StringView name, Span<uint8> bytes, bool validate = true)
	{
		Error.Try!(wasmtime_module_new(engine.handle, bytes.Ptr, (.)bytes.Length, let handle));
		init(handle, name);
		return .Ok;
	}

	public Result<void, IErr> Serialize(List<uint8> output)
	{
		Error.Try!(wasmtime_module_serialize(this.handle, var array));
		//defer Bytes(&array).Dispose(); //fixme
		((Span<uint8>)array).CopyTo(output);
		return .Ok;
	}

	public Result<void, IErr> FromDeserialized(Engine engine, StringView name, Span<uint8> bytes)
	{
		Error.Try!(wasmtime_module_deserialize(engine.handle, bytes.Ptr, (.)bytes.Length, let handle));
		init(handle, name);
		return .Ok;
	}

	public Result<void, IErr> FromDeserializedFile(Engine engine, StringView name, String path)
	{
		Error.Try!(wasmtime_module_deserialize_file(engine.handle, path.CStr(), let handle));
		init(handle, name);
		return .Ok;
	}

	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_module_new(void* engine, uint8* bytes, uint size, out void* handle);
	[Import(Engine.dll), CLink] static extern void wasmtime_module_delete(void* module);
	/*[Import(Engine.dll), CLink] static extern void wasmtime_module_imports(void* module, out ImportTypeArray imports);
	[Import(Engine.dll), CLink] static extern void wasmtime_module_exports(void* module, out ExportTypeArray exports);
	*/
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_module_serialize(void* module, out Bytes bytes);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_module_deserialize(void* engine, uint8* bytes, uint size, out void* handle);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_module_deserialize_file(void* engine, char8* path, out void* handle);
}