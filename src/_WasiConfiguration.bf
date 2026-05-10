namespace Wasmtime;
using System;
using System.Collections;

/// The permissions granted for a directory when preopening it.
[CRepr]
public enum WasiDirectoryPermissions : uint8
{
	Read = 1,
	Write = 2
}

/// The permissions granted for files when preopening a directory.
[CRepr]
public enum WasiFilePermissions : uint8
{
	Read = 1,
	Write = 2
}

public class WasiConfiguration
{
	public void* handle ~ wasi_config_delete(_);
	private readonly List<String> _args = new .() ~ DeleteContainerAndItems!(_);
	private readonly List<(String Name, String Value)> _vars;
	private String _standardInputPath ~ delete _;
	private String _standardOutputPath ~ delete _;
	private String _standardErrorPath ~ delete _;
	private readonly List<(String Path, String GuestPath, WasiDirectoryPermissions directoryPermissions, WasiFilePermissions filePermissions)> _preopenDirs = new .();
	private bool _inheritArgs = false;
	private bool _inheritEnv = false;
	private bool _inheritStandardInput = false;
	private bool _inheritStandardOutput = false;
	private bool _inheritStandardError = false;

	public ~this()
	{
		for (let v in _vars) { delete v.Name; delete v.Value; }
		delete _vars;

		for (let v in _preopenDirs) { delete v.Path; delete v.GuestPath; }
		delete _preopenDirs;
	}

	/// Adds multiple command line arguments to the configuration.
	public void SetArgs(params Span<String> args)
	{
		if (_inheritArgs)
		{
			_args.Clear();
			_inheritArgs = false;
		}
		_args.AddRange(args);
	}

	/// Adds multiple environment variables to the configuration.
	public void SetEnvironmentVariables(params Span<(String, String)> vars)
	{
		_inheritEnv = false;
		for (var v in vars)
			_vars.Add(v);
	}

	/// Sets the configuration to inherit environment variables.
	/// Any explicitly specified environment variables will be removed.
	public void SetInheritedEnvironment()
	{
		_inheritEnv = true;
		_vars.Clear();
	}

	/// Sets the configuration to use the given file path as stdin.
	public void SetStdIn(String path)
	{
		_inheritStandardInput = false;
		_standardInputPath = path;
	}

	/// Sets the configuration to inherit stdin.
	public void SetInheritedStdIn()
	{
		_inheritStandardInput = true;
		_standardInputPath = null;
	}

	/// Sets the configuration to use the given file path as stdout.
	public void SetStdOut(String path)
	{
		_inheritStandardOutput = false;
		_standardOutputPath = path;
	}

	/// Sets the configuration to inherit stdout.
	/// Any explicitly specified stdout file will be removed.
	public void SetInheritedStdOut()
	{
		_inheritStandardOutput = true;
		_standardOutputPath = null;
	}

	/// Sets the configuration to use the given file path as stderr.
	public void SetStdErr(String path)
	{
		_inheritStandardError = false;
		_standardErrorPath = path;
	}

	/// Sets the configuration to inherit stderr.
	/// Any explicitly specified stderr file will be removed.
	public void SetInheritedStdErr()
	{
		_inheritStandardError = true;
		_standardErrorPath = null;
	}

	/// Adds a preopen directory to the configuration.
	/// path - The path to the directory to add.
	/// guestPath - The path the guest will use to open the directory.
	/// directoryPermissions - The permissions that wasm will have to operate on param "guestPath". This can be used, for example, to provide readonly access to a directory.
	/// filePermissions - The permissions that wasm will have for any file in this directory.
	public void SetPreopenedDirectory(String path, String guestPath, WasiDirectoryPermissions directoryPermissions, WasiFilePermissions filePermissions)
	{
		_preopenDirs.Add((path, guestPath, directoryPermissions, filePermissions));
	}

	private void* Build()
	{
		var config = wasi_config_new();
		setConfigArgs(config);
		setEnvironmentVariables(config);
		setStdIn(config);
		setStdOut(config);
		setStdErr(config);
		setPreopenDirectories(config);
		return config;
	}

	private Result<void, IErr> setConfigArgs(void* config)
	{
		// Don't call wasi_config_inherit_argv as the command line to the program may not be
		// the same as the process' command line (e.g. `dotnet foo.dll foo bar baz` => "foo.dll foo bar baz").
		if (_args.Count == 0)
		{
			return .Ok;
		}

		char8*[] arr = scope .[_args.Count];
		for (let i < _args.Count) arr[i] = _args[i].Ptr;

		if (!wasi_config_set_argv(config, (uint)arr.Count, arr.Ptr))
			return .Err(new FailedValidation(new $"Bad text encoding"));
		return .Ok;
	}

	private Result<void, IErr> setEnvironmentVariables(void* config)
	{
		if (_inheritEnv)
		{
			wasi_config_inherit_env(config);
			return .Ok;
		}
		if (_vars.Count == 0)
		{
			return .Ok;
		}

		char8*[] nameArr = scope .[_args.Count];
		for (let i < _args.Count) nameArr[i] = _args[i].Ptr;

		char8*[] valueArr = scope .[_args.Count];
		for (let i < _args.Count) valueArr[i] = _args[i].Ptr;

		if (!wasi_config_set_env(config, (uint)_vars.Count, nameArr.Ptr, valueArr.Ptr))
			return .Err(new FailedValidation(new $"Bad text encoding"));
		return .Ok;
	}

	private Result<void, IErr> setStdIn(void* config)
	{
		if (_inheritStandardInput)
			wasi_config_inherit_stdin(config);
		else if (!String.IsNullOrEmpty(_standardInputPath) && !wasi_config_set_stdin_file(config, _standardInputPath))
			return .Err(new FailedValidation(new $"Failed to set stdin to file '{_standardInputPath}'."));
		return .Ok;
	}

	private Result<void, IErr> setStdOut(void* config)
	{
		if (_inheritStandardOutput)
			wasi_config_inherit_stdout(config);
		else if (!String.IsNullOrEmpty(_standardOutputPath) && !wasi_config_set_stdout_file(config, _standardOutputPath))
			return .Err(new FailedValidation(new $"Failed to set stdout to file '{_standardOutputPath}'."));
		return .Ok;
	}

	private Result<void, IErr> setStdErr(void* config)
	{
		if (_inheritStandardError)
			wasi_config_inherit_stderr(config);
		else if (!String.IsNullOrEmpty(_standardErrorPath) && !wasi_config_set_stderr_file(config, _standardErrorPath))
			return .Err(new FailedValidation(new $"Failed to set stderr to file '{_standardErrorPath}'."));
		return .Ok;
	}

	private Result<void, IErr> setPreopenDirectories(void* config)
	{
		for (var dir in _preopenDirs)
		{
			if (!wasi_config_preopen_dir(config, dir.Path, dir.GuestPath, (.)dir.directoryPermissions, (.)dir.filePermissions))
				return .Err(new FailedValidation(new $"Failed to preopen directory '{dir.Path}'. WARNING: Operation was still completed partially!"));
		}
		return .Ok;
	}

	[Import(Engine.dll), CLink] static extern void* wasi_config_new();
	[Import(Engine.dll), CLink] static extern void wasi_config_delete(void* config);
	[Import(Engine.dll), CLink] static extern bool wasi_config_set_argv(void* config, uint argc, char8** argv);
	[Import(Engine.dll), CLink] static extern bool wasi_config_set_env(void* config, uint envc, char8** names, char8** values);
	[Import(Engine.dll), CLink] static extern void wasi_config_inherit_env(void* config);
	[Import(Engine.dll), CLink] static extern bool wasi_config_set_stdin_file(void* config, char8* path);
	[Import(Engine.dll), CLink] static extern void wasi_config_inherit_stdin(void* config);
	[Import(Engine.dll), CLink] static extern bool wasi_config_set_stdout_file(void* config, char8* path);
	[Import(Engine.dll), CLink] static extern void wasi_config_inherit_stdout(void* config);
	[Import(Engine.dll), CLink] static extern bool wasi_config_set_stderr_file(void* config, char8* path);
	[Import(Engine.dll), CLink] static extern void wasi_config_inherit_stderr(void* config);
	[Import(Engine.dll), CLink] static extern bool wasi_config_preopen_dir(void* config, char8* path, char8* guestPath, uint dirPerms, uint filePerms);
}
