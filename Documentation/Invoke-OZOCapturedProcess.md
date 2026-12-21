# Invoke-OZOCapturedProcess

Module: [OZO](../README.md)

Runs a program without a window, and returns its exit code and output, with an optional time limit.

## Syntax

### Default (Default)

```Syntax
Invoke-OZOCapturedProcess
    [-FilePath] <String>
    [[-Arguments] <String>]
    [[-WorkingDirectory] <String>]
    [[-Environment] <Hashtable>]
    [[-TimeoutSeconds] <Int32>]
    [<CommonParameters>]
```

## Description

The `Invoke-OZOCapturedProcess` function starts a program with `System.Diagnostics.ProcessStartInfo`, without the shell or a window, waits for it to finish, and returns one object with its exit code, standard output and standard error. It reads both outputs as UTF-8 while the program runs, so a program that writes a lot can't get stuck.

The program's standard input is empty, so a program that tries to prompt there reads the end of the input instead of waiting. With `TimeoutSeconds`, a program that takes too long is stopped, together with every program it started; pressing Ctrl+C stops them too.

The function throws when the program can't be started. A failing exit code or a time-out doesn't throw: check `ExitCode` and `TimedOut`.

To let a program use this console instead, use [Invoke-OZOProcess](Invoke-OZOProcess.md).

## Examples

### Example 1: Run Git without console prompts, for at most a minute

```powershell
$Result = Invoke-OZOCapturedProcess -FilePath "C:\Program Files\Git\cmd\git.exe" -Arguments "ls-remote https://github.com/onezeroone-dev/OZO-PowerShell-Module" -Environment @{ GIT_TERMINAL_PROMPT = "0" } -TimeoutSeconds 60
```

`$Result.ExitCode` is 0 on success, and `$Result.StandardOutput` holds the repository's branches and tags.

### Example 2: Run a tool from its own folder without one of the environment variables

```powershell
Invoke-OZOCapturedProcess -FilePath "C:\Tools\tool.exe" -Arguments (ConvertTo-OZOQuotedArgument -Value "C:\My Files\") -WorkingDirectory "C:\Tools" -Environment @{ TOOL_DEBUG = $null }
```

This command runs a tool without the `TOOL_DEBUG` variable, passing a path that contains a space.

## Parameters

### -Arguments

Specifies the program's command line, quoted as the program expects (see `ConvertTo-OZOQuotedArgument`). The default is none.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 1 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Environment

Specifies environment variables to change for the program only, as a hashtable of names and values. A value of `$null` removes the variable, and an empty string sets it to nothing. The program inherits every other variable from this process.

#### Parameter properties

| | |
|---|---|
| Type: | Hashtable |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 3 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -FilePath

Specifies the program to start. Give its full path.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 0 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -TimeoutSeconds

Specifies how many seconds the program may run before it is stopped, up to 2147483. The default, 0, means no limit.

#### Parameter properties

| | |
|---|---|
| Type: | Int32 |
| Default value: | 0 |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 4 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -WorkingDirectory

Specifies the folder to start the program in. A relative path is resolved from the current PowerShell location. The default is this process's working folder.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 2 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Management.Automation.PSCustomObject

| Property | Type | Value |
|----------|------|-------|
| ExitCode | Int32 | The program's exit code, or `$null` when it was stopped at the time limit. |
| StandardOutput | String | What the program wrote to standard output. |
| StandardError | String | What the program wrote to standard error. |
| TimedOut | Boolean | Whether the program was stopped at the time limit. |

## Notes

- The function doesn't support `WhatIf`: wrap the call in the script's own `ShouldProcess` check where the program changes the computer.
- Give `FilePath` as a full path: a bare name is looked up in folders such as the current folder, which someone else may be able to write to.
- The function throws a `System.ArgumentException` when `WorkingDirectory` exists but isn't a file system folder, or when an `Environment` name isn't valid.
- After a time-out, the outputs hold what was read before the program was stopped.
- When the program ends but one it started keeps running with the same outputs, the function returns after about five seconds with the output so far, and leaves that other program running.
- To find every program that the program started, the function runs it in a Windows job object. A program can't leave that job object: a request to break away from it fails. A program that Windows starts on the program's behalf, such as a scheduled task, a service, an elevated program or one started through WMI, isn't stopped. If Windows doesn't allow the job object, a program whose own parent has already ended isn't stopped either.
- The time limit is for programs you trust. It isn't a security boundary: a program that tries to can start others that aren't stopped.
- In Windows PowerShell 5.1, if another runspace keeps the console's input encoding locked for more than 10 seconds, the program starts anyway, and its standard input may start with a byte order mark; `-Verbose` says when this happens. Time spent waiting counts against `TimeoutSeconds`, so if the wait is longer than the limit, the program is stopped as soon as it starts.
- Both outputs are held in memory, so don't use the function for a program that writes gigabytes.
- The child inherits this process's `PSModulePath`. When starting Windows PowerShell from PowerShell 7, remove it with `-Environment @{ PSModulePath = $null }`.

## Related Links

- [ConvertTo-OZOQuotedArgument](ConvertTo-OZOQuotedArgument.md)
- [Invoke-OZOProcess](Invoke-OZOProcess.md)
- [ProcessStartInfo class (Microsoft .NET documentation)](https://learn.microsoft.com/dotnet/api/system.diagnostics.processstartinfo)
