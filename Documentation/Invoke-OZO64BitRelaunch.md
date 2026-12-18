# Invoke-OZO64BitRelaunch

Module: [OZO](../README.md)

Runs a script again in 64-bit Windows PowerShell and returns that run's exit code and the messages to log.

## Syntax

### Default (Default)

```Syntax
Invoke-OZO64BitRelaunch
    [-ScriptPath] <String>
    [-BoundParameters] <Hashtable>
    [-MarkerName] <String>
    [[-SwitchName] <String[]>]
    [[-ValueName] <String[]>]
    [[-MessageAction] <ScriptBlock>]
    [-InheritExecutionPolicy]
    [<CommonParameters>]
```

## Description

The `Invoke-OZO64BitRelaunch` function runs a script again in 64-bit Windows PowerShell, with the same parameters (see `Get-OZORelaunchArgument`), waits for it, and returns its exit code. Call it from a script running in 32-bit Windows PowerShell on 64-bit Windows (see `Test-OZOWow64Process`), where System32 and Program Files point at the 32-bit folders.

It starts `powershell.exe` from Sysnative, which reaches the 64-bit System32 from a 32-bit process, under the Windows folder that `[Environment]::GetFolderPath` returns. Before it starts the child, it sets the environment variable named by `MarkerName` to 1 for this process, which the child inherits, and it removes the variable again afterwards. A child that is somehow still 32-bit finds the variable and fails, instead of relaunching again.

The function writes nothing to a log. It returns an object with `ExitCode`, which is the child's exit code, or 1 when the relaunch can't run, and `Messages`, each with a `Level` (Information or Error) and a `Text`, for the script to log. To log each message as it happens, so it appears in the log before the child's own messages, use `MessageAction`.

## Examples

### Example 1: Run a script again in 64-bit Windows PowerShell

```powershell
If (Test-OZOWow64Process) {
    $Relaunch = Invoke-OZO64BitRelaunch -ScriptPath $PSCommandPath -BoundParameters $PSBoundParameters -MarkerName "OZO_EXAMPLE_RELAUNCHED" -SwitchName "Reboot" -MessageAction { Param($Level,$Text) Write-OZOLog -Message $Text -Level $Level }
    exit $Relaunch.ExitCode
}
```

When the script was started in 32-bit Windows PowerShell on 64-bit Windows, this command runs it again in 64-bit Windows PowerShell, logs each message with the script's own `Write-OZOLog` function, and exits with the child's exit code.

## Parameters

### -BoundParameters

Specifies the script's `$PSBoundParameters`.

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
| Position: | 1 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -InheritExecutionPolicy

Indicates that the function passes on this session's effective execution policy instead of `-ExecutionPolicy Bypass` (see `Get-OZORelaunchArgument`). Use it when the script runs under a policy such as AllSigned that isn't set by Group Policy, so the child checks the script's signature again rather than running whatever the file holds by then. Without it, the child runs with Bypass, as the scripts' own copies of this code ran it.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -MarkerName

Specifies the name of the environment variable that marks the child as a relaunch, such as `OZO_EXAMPLE_RELAUNCHED`. Use a name unique to the script.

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
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -MessageAction

Specifies a script block to run for each message as it happens, with the level and the text as its two arguments. Its output is discarded, and an error it throws isn't caught. The messages are returned in `Messages` as well.

#### Parameter properties

| | |
|---|---|
| Type: | ScriptBlock |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 5 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -ScriptPath

Specifies the full path of the script, usually `$PSCommandPath`. It can be empty, which fails with exit code 1.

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

### -SwitchName

Specifies the names of the script's switch parameters to pass on. `WhatIf`, `Confirm`, `Verbose` and `Debug` are always passed on when set.

#### Parameter properties

| | |
|---|---|
| Type: | String[] |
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

### -ValueName

Specifies the names of the script's string parameters to pass on.

#### Parameter properties

| | |
|---|---|
| Type: | String[] |
| Default value: | None |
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

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Management.Automation.PSCustomObject

The function returns an object with `ExitCode` (Int32) and `Messages` (each with `Level` and `Text`).

## Notes

- For Windows PowerShell 5.1 only: from PowerShell 7 it would start Windows PowerShell, not PowerShell 7.
- The function doesn't support `WhatIf` itself, on purpose: it passes `WhatIf` on to the child, which then reports what it would do.
- Sysnative exists only for 32-bit processes, so from a 64-bit process the start fails and the function returns exit code 1.

## Related Links

- [Test-OZOWow64Process](Test-OZOWow64Process.md)
- [Get-OZORelaunchArgument](Get-OZORelaunchArgument.md)
- [Test-OZOProcessScript](Test-OZOProcessScript.md)
- [File System Redirector (Microsoft documentation)](https://learn.microsoft.com/windows/win32/winprog64/file-system-redirector)
