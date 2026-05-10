namespace Wasmtime;
using System;
using System.Collections;

public static class Convert {

	public static Result<void, IErr> Wat2Wasm(StringView wat, out uint8[] wasm)
	{
		wasm = null;
		Error.Try!(wasmtime_wat2wasm(wat, let bytes));
		wasm = new uint8[bytes.Length];
		((Span<uint8>)bytes).CopyTo(wasm);
		return .Ok;
	}

	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_wat2wasm(StringView wat, out Bytes wasm);
}

[CRepr, WasmtimeArray("wasm_byte_vec", "char8")]
public struct Text : IDisposable
{
	public static implicit operator StringView(Self v) => .(v.Ptr, v.Length);
	public static implicit operator Self(StringView v) => .(v.Length, v.Ptr);
}

[CRepr, WasmtimeArray("wasm_byte_vec", "uint8")]
public struct Bytes : IDisposable
{
}

struct WasmtimeArrayAttribute : this(String name, String T), Attribute, IOnTypeInit
{
	[Comptime]
	public void OnTypeInit(Type type, Self* prev)
	{
		let uninitLink = scope $"{name}_new_uninit";
		if (name == "wasm_valtype_vec") {
			uninitLink.Set(scope $"{name}_new_uninitialized");
		}

		Compiler.EmitTypeBody(type, scope $"""
			public int Length;
			public {T}* Ptr;
			//private bool _beefDeleted = false;

			public this(int length, {T}* ptr) {{ Length = length; Ptr = ptr; }}

			public Self Copy() => {name}_new(..let ret, this);
			public void CopyTo(ref Self to) => {name}_copy(ref to, this);
			public void Dispose() mut => {name}_delete(ref this);

			public static Self NewEmpty() => {name}_new_empty(..let ret);
			public static Self NewEmpty(int length) => {uninitLink}(..let ret, length);
			
			public static implicit operator Span<{T}>(Self v) => .(v.Ptr, v.Length);
			public static implicit operator Self(Span<{T}> v) => .(v.Length, v.Ptr);
			public ref {T} this[int idx] => ref Ptr[idx];

			public ref {T} this[int idx]
			{{
				[Unchecked, Inline] get => ref Ptr[idx];
				[Checked] get
				{{
					Runtime.Assert((uint)idx < (uint)Length);
					return ref Ptr[idx];
				}}
			}}

			[Import(Engine.dll), CLink] static extern void {name}_delete(ref Self);
			[Import(Engine.dll), CLink] static extern void {name}_new_empty(out Self);
			[Import(Engine.dll), CLink] static extern void {name}_new(out Self, Self);
			[Import(Engine.dll), CLink] static extern void {uninitLink}(out Self, int size);
			[Import(Engine.dll), CLink] static extern void {name}_copy(ref Self, in Self);
			""");
	}
}

struct WasmtimeEnumAttribute : this(String defs), Attribute, IOnTypeInit
{
	[Comptime]
	public void OnTypeInit(Type type, Self* prev)
	{

		let code = scope $"""
		""";

		if (defs != null)
		for (var def in defs.Split(',')) {
			def.Trim();
			let name = def[0..<def.IndexOf(' ')];
			let type = def[def.IndexOf(' ')+1..<^1];

			code += scope $"""
				//public static {name}(
			""";
		}


		Compiler.EmitTypeBody(type, code);
	}

}

public class WasmtimeEnumGenerator : Compiler.Generator
{
	public override String Name => "Wasmtime enum"; // This is was the generator will show up as in the "Generator" dropdown

	public override void InitUI()
	{
	    AddEdit("name", "Struct name", "");
		AddEdit("fields", "Fields", "");
	}

	public override void Generate(String outFileName, String outText, ref Flags generateFlags)
	{
		generateFlags |= .AllowRegenerate;

	    var name = mParams["name"];

		outFileName += name;
		outText.AppendF($"""
	    namespace {Namespace} {{

	    public struct {name}
	    {{
	    }}
	    """);
	}
}
