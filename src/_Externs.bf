namespace Wasmtime;
using System;

[CRepr, Packed]
public struct ExternFunc : IHashable
{
	public uint64 store;
	public void* __private;

	public int GetHashCode() => (.)(store ^ (uint)__private);
	public bool IsNull() => store == 0;
}

[CRepr]
public struct ExternTable : IHashable
{
	public uint64 store;
	public uint __private1;
	private uint32 __pad;
	public uint __private2;

	public int GetHashCode() => (.)(store ^ __private1 ^ __private2);
}

[CRepr]
public struct ExternMemory : IHashable
{
	public uint64 store;
	public uint32 __private1;
	private uint32 __pad;
	public uint32 __private2;

	public int GetHashCode() => (.)(store ^ __private1 ^ __private2);
}

[CRepr]
public struct ExternInstance
{
	public uint64 store;
	public uint __private;
}

[CRepr]
public struct ExternGlobal
{
	public uint64 store;
	public uint32 __private1;
	public uint32 __private2;
	public uint32 __private3;
}

[CRepr]
public struct Extern : IDisposable
{
	public Kind Kind;
	public Union Of;

	public static Self Func(ExternFunc v) => .{ Kind = .Func, Of = .{ Func = v } };
	public static Self Global(ExternGlobal v) => .{ Kind = .Global, Of = .{ Global = v } };
	public static Self Table(ExternTable v) => .{ Kind = .Table, Of = .{ Table = v } };
	public static Self Memory(ExternMemory v) => .{ Kind = .Memory, Of = .{ Memory = v } };
	public static Self SharedMemory(void* v) => .{ Kind = .SharedMemory, Of = .{ SharedMemory = v } };

	public ExternFunc? asFunc() => Kind == .Func ? Of.Func : null;
	public ExternGlobal? asGlobal() => Kind == .Global ? Of.Global : null;
	public ExternTable? asTable() => Kind == .Table ? Of.Table : null;
	public ExternMemory? asMemory() => Kind == .Memory ? Of.Memory : null;
	public void* asSharedMemory() => Kind == .SharedMemory ? Of.SharedMemory : null;

	public enum Kind : uint8 {
		case Func;
		case Global;
		case Table;
		case Memory;
		case SharedMemory;
	}

	[CRepr, Union]
	public struct Union {
		public ExternFunc Func;
		public ExternGlobal Global;
		public ExternTable Table;
		public ExternMemory Memory;
		public void* SharedMemory;
	}

	public void Dispose() => wasmtime_extern_delete(this);
	[Import(Engine.dll), CLink] static extern void wasmtime_extern_delete(in Extern self);
}
