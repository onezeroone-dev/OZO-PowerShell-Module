# Get-OZORelaunchArgument

Module: [OZO](../README.md)

Builds the command line that runs a script again in Windows PowerShell with the same parameters.

## Syntax

### Default (Default)

```Syntax
Get-OZORelaunchArgument
    [-ScriptPath] <String>
    [-BoundParameters] <Hashtable>
    [[-HostArgument] <String[]>]
    [[-SwitchName] <String[]>]
    [[-ValueName] <String[]>]
    [-InheritExecutionPolicy]
    [<CommonParameters>]
```

## Description

The `Get-OZORelaunchArgument` function returns the arguments for `powershell.exe` that run a script again: `-NoProfile`, `-ExecutionPolicy Bypass` (or this session's policy, with `InheritExecutionPolicy`), `-NonInteractive` when this host was started with it, then `-File` with the script path, quoted.

It passes on each parameter named in `ValueName` that the script was given, as `-Name:"value"` with the value quoted so the child reads it back unchanged (an empty value is passed as `-Name ""`). It then passes on each switch named in `SwitchName`, and the common switches `WhatIf`, `Confirm`, `Verbose` and `Debug`, when it is set; a switch that isn't given, or is given as false, is left out. `Invoke-OZO64BitRelaunch` uses it.

## Examples

### Example 1: Build the command line for a script with a switch and a value

```powershell
Get-OZORelaunchArgument -ScriptPath "C:\Scripts\x.ps1" -BoundParameters @{ Reboot = [Switch]$true; Name = "Lab PC" } -SwitchName "Reboot" -ValueName "Name" -HostArgument @()
```

```Output
-NoProfile -ExecutionPolicy Bypass -File "C:\Scripts\x.ps1" -Name:"Lab PC" -Reboot
```

This command passes on the `Name` value and the `Reboot` switch.

### Example 2: Pass on the session's execution policy

```powershell
Get-OZORelaunchArgument -ScriptPath "C:\Scripts\x.ps1" -BoundParameters @{} -HostArgument @() -InheritExecutionPolicy
```

```Output
-NoProfile -ExecutionPolicy AllSigned -File "C:\Scripts\x.ps1"
```

In a session whose effective policy is AllSigned, this command passes that policy on instead of Bypass.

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

### -HostArgument

Specifies this host's command-line arguments, used to find `-NonInteractive`. The default is `[Environment]::GetCommandLineArgs()`. A first item that isn't a parameter, such as the path of `powershell.exe`, is skipped.

#### Parameter properties

| | |
|---|---|
| Type: | String[] |
| Default value: | [Environment]::GetCommandLineArgs() |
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

### -InheritExecutionPolicy

Indicates that the function passes on this session's effective execution policy (`Get-ExecutionPolicy`) instead of Bypass, or no `-ExecutionPolicy` at all when it is Undefined. Use it when the script runs under a policy such as AllSigned that is set on the command line or by local policy rather than Group Policy. With Bypass, the child would run the script file without checking its signature again, so anyone who could change the file between the two starts could run unsigned code with the script's rights. Without this switch, the child gets `-ExecutionPolicy Bypass`, as the scripts' own copies of this code gave it. Group Policy settings for the execution policy override the command line either way.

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

### -ScriptPath

Specifies the full path of the script.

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

Specifies the names of the script's switch parameters to pass on, in order. `WhatIf`, `Confirm`, `Verbose` and `Debug` are always passed on when set, after these.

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

Specifies the names of the script's string parameters to pass on, in order, before the switches. Each value must be a single string, not a collection.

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

### System.String

The function returns the arguments as one command line.

## Notes

- Values use the `-Name:"value"` form because `powershell.exe -File` reads a separate argument that starts with a dash as a parameter name, not a value.
- Parameter names are matched without regard to case.
- The function throws a `System.ArgumentException` when a value named in `ValueName` is a collection.
- Don't pass secrets as values: a command line can be read by other processes and recorded by process-creation auditing.
- A switch given as `-Confirm:$false` isn't passed on, so the child uses its own default.

## Related Links

- [Invoke-OZO64BitRelaunch](Invoke-OZO64BitRelaunch.md)
- [ConvertTo-OZOQuotedArgument](ConvertTo-OZOQuotedArgument.md)
- [about_PowerShell_exe](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_powershell_exe)
