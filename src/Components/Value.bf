namespace Wasmtime;
using System;
using System.Interop;

/*
public static {
	public static void Dispose(this Value* v) => Value.Dispose(v);
}
*/

struct Value: IDisposable
{
	public Kind kind;
	public Union raw;

	public mixin Ensure(Kind kind) {
		if (this.kind != kind) {
			return;
		}
	}

	public enum Kind: int
	{
		Bool = 0,
		S8 = 1,
		U8 = 2,
		S16 = 3,
		U16 = 4,
		S32 = 5,
		U32 = 6,
		S64 = 7,
		U64 = 8,
		F32 = 9,
		F64 = 10,
		Char = 11,
		String = 12,
		List = 13,
		Record = 14,
		Tuple = 15,
		Variant = 16,
		Enum = 17,
		Option = 18,
		Result = 19,
		Flags = 20,
	}

	public struct Union
	{
		public bool bool;
		public int8 s8;
		public uint8 u8;
		public int16 s16;
		public uint16 u16;
		public int32 s32;
		public uint32 u32;
		public int64 s64;
		public uint64 u64;
		public float f32;
		public double f64;
		public char32 char;
		public Text string;
		public List list;
		public Record record;
		public Tuple tuple;
		public Variant variant;
		public Text enumeration;
		public Value* option;
		public Result result;
		public Flags flags;
	}
	
	[Import(Engine.dll), LinkName("wasmtime_component_val_delete")]
	public static extern void Dispose(Self* v);

	public void Dispose() mut {
		switch(kind) {
		case .Variant: raw.variant.Dispose();
		case .Result: raw.result.Dispose();
		case .List: raw.list.Dispose();
		case .Tuple: raw.tuple.Dispose();
		case .Record: raw.record.Dispose();
		case .Flags: raw.flags.Dispose();
		case .String: ThrowUnimplemented(); //fixme
		default:
		}
	}

	[Import(Engine.dll), LinkName("wasmtime_component_val_new")]
	public static extern Self* Create();

	public static Self Bool(bool v) => .{ kind = .Bool, raw = .{ bool = v } };
	public static Self S8(int8 v) => .{ kind = .S8, raw = .{ s8 = v } };
	public static Self U8(uint8 v) => .{ kind = .U8, raw = .{ u8 = v } };
	public static Self S16(int16 v) => .{ kind = .S16, raw = .{ s16 = v } };
	public static Self U16(uint16 v) => .{ kind = .U16, raw = .{ u16 = v } };
	public static Self S32(int32 v) => .{ kind = .S32, raw = .{ s32 = v } };
	public static Self U32(uint32 v) => .{ kind = .U32, raw = .{ u32 = v } };
	public static Self S64(int64 v) => .{ kind = .S64, raw = .{ s64 = v } };
	public static Self U64(uint64 v) => .{ kind = .U64, raw = .{ u64 = v } };
	public static Self F32(float v) => .{ kind = .F32, raw = .{ f32 = v } };
	public static Self F64(double v) => .{ kind = .F64, raw = .{ f64 = v } };
	public static Self Char(char32 v) => .{ kind = .Char, raw = .{ char = v } };

	public static Self Record(params Span<Record.Entry> values) {
		let rec = Record.NewEmpty(values.Length);
		for (let i < values.Length) {
			rec[i] = values[i];
		}
		return .{ kind = .Record, raw = .{ record = rec }};
	}

	[CRepr]
	public struct Variant: IDisposable
	{
		public Text discriminant;
		public Value* value;

		public void Dispose() => Value.Dispose(value);
	}

	[CRepr]
	public struct Result: IDisposable
	{
		public bool ok;
		public Value* value;

		public void Dispose() => Value.Dispose(value);
	}

	[CRepr, WasmtimeArray("wasmtime_component_valflags", "Text")]
	public struct Flags: IDisposable { }

	[CRepr, WasmtimeArray("wasmtime_component_vallist", "Value")]
	public struct List: IDisposable { }
	
	[CRepr, WasmtimeArray("wasmtime_component_valtuple", "Value")]
	public struct Tuple: IDisposable { }
	
	[CRepr, WasmtimeArray("wasmtime_component_valrecord", "Entry")]
	public struct Record: IDisposable
	{
		[CRepr]
		public struct Entry: this(Text Name, Value Value);
	}

}