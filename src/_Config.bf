namespace Wasmtime;
using System;

/// Represents a configuration used to create Engine instances.
public class Config
{
	public void* handle; //todo ~ wasm_config_delete(_);

	public this()
	{
		handle = wasm_config_new();
	}

	public void SetDebugInfo(bool enable) => wasmtime_config_debug_info_set(handle, enable);
	public void SetEpochInterruption(bool enable) => wasmtime_config_epoch_interruption_set(handle, enable);
	public void SetFuelConsumption(bool enable) => wasmtime_config_consume_fuel_set(handle, enable);
	public void SetWasmThreads(bool enable) => wasmtime_config_wasm_threads_set(handle, enable);
	public void SetReferenceTypes(bool enable) => wasmtime_config_wasm_reference_types_set(handle, enable);
	public void SetSIMD(bool enable) => wasmtime_config_wasm_simd_set(handle, enable);
	public void SetBulkMemory(bool enable) => wasmtime_config_wasm_bulk_memory_set(handle, enable);
	public void SetMultiValue(bool enable) => wasmtime_config_wasm_multi_value_set(handle, enable);
	public void SetMultiMemory(bool enable) => wasmtime_config_wasm_multi_memory_set(handle, enable);
	public void SetMemory64(bool enable) => wasmtime_config_wasm_memory64_set(handle, enable);
	public void SetCraneliftDebugVerifier(bool enable) => wasmtime_config_cranelift_debug_verifier_set(handle, enable);
	public void SetCompilerStrategy(CompilerStrategy strategy) => wasmtime_config_strategy_set(handle, (uint8)strategy);
	public void SetOptimizationLevel(OptimizationLevel level) => wasmtime_config_cranelift_opt_level_set(handle, (uint8)level);
	public void SetProfilingStrategy(ProfilingStrategy strategy) => wasmtime_config_profiler_set(handle, (uint8)strategy);
	public void SetStaticMemoryMaximumSize(uint64 size) => wasmtime_config_memory_reservation_set(handle, size);
	public void SetMaximumStackSize(uint size) => wasmtime_config_max_wasm_stack_set(handle, size);
	
	/// Sets the size of the guard region used at the end of a linear memory’s address space reservation
	/// size - The size, in bytes, of the guard region used at the end of a linear memory’s address space reservation
	public void SetMemoryGuardSize(uint64 size) => wasmtime_config_memory_guard_size_set(handle, size);

	/// Configures whether, when on macOS, Mach ports are used for exception handling
	/// instead of traditional Unix-based signal handling.
	/// This option defaults to true, using Mach ports by default.
	/// enable - True to enable Mach ports or false to disable.
	public void SetMacosMachPorts(bool enable) => wasmtime_config_macos_use_mach_ports(handle, enable);

	/// Configures whether Cranelift should perform a NaN-canonicalization pass.
	/// 
	/// When Cranelift is used as a code generation backend this will configure
	/// it to replace NaNs with a single canonical value.This is useful for users
	/// requiring entirely deterministic WebAssembly computation.
	/// 
	/// This is not required by the WebAssembly spec, so it is not enabled by default.
	/// 
	/// The default value for this is `false`
	/// enable - True to enable the Cranelift nan canonicalization or false to disable.
	public void SetCraneliftNaNCanonicalization(bool enable) => wasmtime_config_cranelift_nan_canonicalization_set(handle, enable);
	
	/// Sets the path to the Wasmtime cache configuration to use.
	/// If the path is null, the default Wasmtime cache configuration will be used.
	/// path - The path to the cache configuration file to use or null to load the default configuration.
	public Result<void> SetCacheConfig(StringView path)
	{
		Error.Try!(wasmtime_config_cache_config_load(handle, path.Ptr));
		return .Ok;
	}

	/// Sets whether or not to enable WebAssembly Relaxed SIMD support. New SIMD instructions that may be non-deterministic across different hosts unless deterministic mode is enabled.
	/// enable - True to enable WebAssembly Relaxed SIMD support or false to disable.
	/// deterministic - True to enable deterministic mode for WebAssembly Relaxed SIMD or false to allow non-deterministic execution.
	public void SetRelaxedSIMD(bool enable, bool deterministic)
	{
		wasmtime_config_wasm_relaxed_simd_set(handle, enable);
		wasmtime_config_wasm_relaxed_simd_deterministic_set(handle, deterministic);
	}

	[CRepr]
	public enum CompilerStrategy : uint8
	{
		Auto,
		Cranelift
	}

	[CRepr]
	public enum OptimizationLevel : uint8
	{
		None,
		Speed,
		SpeedAndSize
	}

	[CRepr]
	public enum ProfilingStrategy : uint8
	{
		None,
		/// Linux "jitdump" profiling.
		JitDump,
		/// VTune code profiling.
		VTune,
		/// Linux "perfmap" profiling.
		PerfMap
	}

	[Import(Engine.dll), CLink] static extern void* wasm_config_new();
	[Import(Engine.dll), CLink] static extern void wasm_config_delete(void* config);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_debug_info_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_epoch_interruption_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_consume_fuel_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_max_wasm_stack_set(void* config, uint size);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_threads_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_reference_types_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_simd_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_relaxed_simd_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_relaxed_simd_deterministic_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_bulk_memory_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_multi_value_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_multi_memory_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_wasm_memory64_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_strategy_set(void* config, uint8 strategy);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_cranelift_debug_verifier_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_cranelift_nan_canonicalization_set(void* config, bool enable);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_cranelift_opt_level_set(void* config, uint8 level);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_profiler_set(void* config, uint8 strategy);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_memory_reservation_set(void* config, uint64 size);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_memory_guard_size_set(void* config, uint64 size);
	[Import(Engine.dll), CLink] static extern Error.Handle wasmtime_config_cache_config_load(void* config, char8* path);
	[Import(Engine.dll), CLink] static extern void wasmtime_config_macos_use_mach_ports(void* config, bool enable);
}
