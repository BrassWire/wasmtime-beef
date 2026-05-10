namespace Wasmtime;
using System;

public class Engine
{
	public const String dll = "wasmtime.dll";

	public void* handle ~ wasm_engine_delete(_);

	public this()
	{
		handle = wasm_engine_new();
	}

	public this(Config config)
	{
		handle = wasm_engine_new_with_config(config.handle);
	}

	/// Increments the epoch for epoch-based interruption
	public void IncrementEpoch() => wasmtime_engine_increment_epoch(handle);

	[Import(Engine.dll), CLink] static extern void* wasm_engine_new();
	[Import(Engine.dll), CLink] static extern void* wasm_engine_new_with_config(void* config);
	[Import(Engine.dll), CLink] static extern void wasm_engine_delete(void* engine);
	[Import(Engine.dll), CLink] static extern void wasmtime_engine_increment_epoch(void* engine);
}