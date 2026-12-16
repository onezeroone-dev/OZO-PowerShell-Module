# Test-OZOProcessScript

Module: [OZO](../README.md)

Tests whether this PowerShell process was started to run a script with -File, and not with -NoExit.

## Syntax

### Default (Default)

```Syntax
Test-OZOProcessScript
    [-ScriptPath] <String>
    [[-CommandLineArgument] <String[]>]
    [<CommonParameters>]
```

## Description

The `Test-OZOProcessScript` function returns `True` when the first script named on this process's command line has the same file name as the script you give, and the command line has no `-NoExit`; otherwise it returns `False`.

A script uses it to decide whether it may call `$Host.SetShouldExit()` before `exit`. A module loaded through `#Requires` can make PowerShell report exit code 0 for a `-File` run, whatever the script passes to `exit`. `SetShouldExit()` sets the code again, but it would also end a console that ran the script with `-NoExit`, or a session that dot-sourced it. The script calls `SetShouldExit()` and `exit` itself.

## Examples

### Example 1: Set the exit code only when the script is the process's -File target

```powershell
If (Test-OZOProcessScript -ScriptPath $PSCommandPath) { $Host.SetShouldExit($ExitCode) }; exit $ExitCode
```

This command sets the process's exit code when this script is the process's `-File` target, then exits with it.

## Parameters

### -CommandLineArgument

Specifies this process's command-line arguments. The default is `[Environment]::GetCommandLineArgs()`.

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
| Position: | 1 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -ScriptPath

Specifies the full path of the script, usually `$PSCommandPath`. An empty path returns `False`.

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

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Boolean

The function returns `True` if the process was started to run the script and not with `-NoExit`, and otherwise `False`.

## Notes

- The function compares file names only, so a script of the same name in another folder also matches.
- Any argument that starts with `-noe`, `--noe` or `/noe` counts as `-NoExit`, even one meant for the script.

## Related Links

- [Invoke-OZO64BitRelaunch](Invoke-OZO64BitRelaunch.md)
- [about_PowerShell_exe](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_powershell_exe)
