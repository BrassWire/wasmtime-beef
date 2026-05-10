namespace Wasmtime;
using System;

public class FailedValidation: this(String Message) {
	public ~this() {
		delete Message;
	}
	public override void ToString(String strBuffer) => strBuffer += Message;
}

public class Error
{
	public Handle Handle ~ wasmtime_error_delete(_);
	public int? ExitStatus;

	private this(Handle handle, int? exitStatus)
	{
		this.Handle = handle;
		this.ExitStatus = exitStatus;
	}

	public StackTrace NewTrace()
		=> wasmtime_error_wasm_trace(Handle, .. let frames);

	public void GetMessage(String strBuffer)
	{
		wasmtime_error_message(Handle, var msgArr);
		strBuffer += (StringView)msgArr;
		//Text(&msgArr).Dispose(); //fixme
	}

	public static mixin Try(Handle handle)
	{
		if (handle.[Friend]ptr != null)
		{
			let status = wasmtime_error_exit_status(handle, let localExitStatus) ? (int?)localExitStatus : null;
			return .Err(new Error(handle, status));
		}
	}

	public override void ToString(String strBuffer)
	{
		strBuffer += scope $"WebAssembly error: ";
		GetMessage(strBuffer);
		using (var trace = NewTrace())
			strBuffer += trace;
	}

	[Import(Engine.dll), CLink] static extern void wasmtime_error_message(Handle, out Text message);
	[Import(Engine.dll), CLink] static extern void wasmtime_error_wasm_trace(Handle, out StackTrace frames);
	[Import(Engine.dll), CLink] static extern void wasmtime_error_delete(Handle);
	[Import(Engine.dll), CLink] static extern bool wasmtime_error_exit_status(Handle, out int exitStatus);

	[CRepr]
	public struct Handle
	{
		private void* ptr;
	}
}

public class Trap
{
	public Handle Handle;
	public Code Code;

	private this(Handle handle, Code code)
	{
		Handle = handle;
		Code = code;
	}

	public StackTrace NewTrace()
		=> wasm_trap_trace(Handle, .. let frames);

	public static mixin Try(Handle handle)
	{
		if (handle.[Friend]ptr != null) {
			if (!wasmtime_trap_code(handle, var code))
				code = .Undefined;
			return .Err(new Trap(handle, code));
		}
	}

	public override void ToString(String strBuffer)
	{
		strBuffer += scope $"WebAssembly trap: {Code}";
		using (var trace = NewTrace())
			strBuffer += trace;
	}

	[Import(Engine.dll), CLink] static extern bool wasmtime_trap_code(Handle, out Code exitCode);
	[Import(Engine.dll), CLink] static extern void wasm_trap_trace(Handle, out StackTrace frames);

	[CRepr]
	public struct Handle
	{
		private void* ptr;
	}

	/// Represents the code associated with a trap.
	[CRepr]
	public enum Code : uint8
	{
		/// The trap has no associated trap code.
		case Undefined = -1;
		/// The trap was the result of exhausting the available stack space.</summary>
		case StackOverflow = 0;
		/// The trap was the result of an out-of-bounds memory access.</summary>
		case MemoryOutOfBounds = 1;
		/// The trap was the result of a wasm atomic operation that was presented with a misaligned linear-memory address.</summary>
		case HeapMisaligned = 2;
		/// The trap was the result of an out-of-bounds access to a table.</summary>
		case TableOutOfBounds = 3;
		/// The trap was the result of an indirect call to a null table entry.</summary>
		case IndirectCallToNull = 4;
		/// The trap was the result of a signature mismatch on indirect call.</summary>
		case BadSignature = 5;
		/// The trap was the result of an integer arithmetic operation that overflowed.</summary>
		case IntegerOverflow = 6;
		/// The trap was the result of an integer division by zero.</summary>
		case IntegerDivisionByZero = 7;
		/// The trap was the result of a failed float-to-int conversion.</summary>
		case BadConversionToInteger = 8;
		/// The trap was the result of executing the `unreachable` instruction.</summary>
		case Unreachable = 9;
		/// The trap was the result of interrupting execution.</summary>
		case Interrupt = 10;
		/// The trap was the result of executing a function that was `canon lift`'d, then `canonlower`'d, then called. 
		/// When the component model feature is enabled this trap represents a function that was `canon lift`'d,
		/// then `canonlower`'d, then called. This combination of creation of a function in the component model
		/// generates a function that always traps and, when called, produces this flavor of trap.
		case AlwaysTrapAdapter = 11;
		/// The trap was the result of running out of the configured fuel amount.</summary>
		case OutOfFuel = 12;
		/// The trap was the result of atomic wait operations on non-shared memory.
		case AtomicWaitNonSharedMemory = 13;
		/// The trap was the result of a call to a null reference.
		case NullReference = 14;
		/// The trap was the result of an attempt to access beyond the bounds of an array.
		case ArrayOutOfBounds = 15;
		/// The trap was the result of an allocation that was too large to succeed.
		case AllocationTooLarge = 16;
		/// The trap was the result of an attempt to cast a reference to a type that it is not an instance of.
		case CastFailure = 17;
		/// The trap was the result of a component calling another component that would have violated the reentrance rules.
		case CannotEnterComponent = 18;
		/// The trap was the result of an async-lifted export failing to return a valid async result.
		/// An async-lifted export failed to produce a result by calling `task.return` before returning `STATUS_DONE`
		/// and/or after all host tasks completed.
		case NoAsyncResult = 19;
		/// The trap was the result of a Pulley opcode executed at runtime when the opcode was disabled at compile time.
		case DisabledOpCode = 20;
	}
}

public struct Frame
{
	private void* handle;

	public int ModuleOffset
		=> (.)wasm_frame_module_offset(handle);

	public bool TryGetModuleName(String strBuffer)
	{
		let name = wasmtime_frame_module_name(handle);
		if (name == default) //fixme
			return false;

		strBuffer += (StringView)name;
		return true;
	}

	public int FuncOffset
		=> (.)wasm_frame_func_offset(handle);

	public bool TryGetFuncName(String strBuffer)
	{
		let name = wasmtime_frame_func_name(handle);
		if (name == default) //fixme
			return false;

		strBuffer += (StringView)name;
		return true;
	}

	public override void ToString(String strBuffer)
	{
		strBuffer += scope $"at {TryGetFuncName(.. scope .())}() on byte {FuncOffset}";
		let moduleName = scope String();
		if (TryGetModuleName(moduleName))
		{
			strBuffer += scope $" [in module {moduleName} on byte {ModuleOffset}]";
		}
	}

	[Import(Engine.dll), CLink] static extern uint wasm_frame_func_offset(void* frame);
	[Import(Engine.dll), CLink] static extern uint wasm_frame_module_offset(void* frame);
	[Import(Engine.dll), CLink] static extern Text wasmtime_frame_func_name(void* frame);
	[Import(Engine.dll), CLink] static extern Text wasmtime_frame_module_name(void* frame);
}

[CRepr, WasmtimeArray("wasm_frame_vec", "Frame")]
public struct StackTrace : IDisposable
{
	public override void ToString(String strBuffer)
	{
		for (let i < Length)
		{
			strBuffer += "\n  ";
			this[i].ToString(strBuffer);
		}
	}
}
