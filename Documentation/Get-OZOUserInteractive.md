# Get-OZOUserInteractive

Module: [OZO](../README.md)

Tests whether the PowerShell session is user-interactive.

## Syntax

### Default (Default)

```Syntax
Get-OZOUserInteractive
```

## Description

The `Get-OZOUserInteractive` function returns `True` if the PowerShell session can prompt the user and otherwise `False`. Use it before a prompt such as `Read-Host` or `Get-OZOYesNo`, which fails in a session that can't prompt.

A session isn't user-interactive when:

- the process isn't interactive, such as a service, or a scheduled task that runs whether or not a user is logged on; or
- PowerShell was started with the `NonInteractive` parameter, which makes prompts fail.

To find `NonInteractive`, the function checks the host's own parameters: the arguments given to `pwsh.exe` or `powershell.exe` before `-File`, `-Command`, `-EncodedCommand`, `-CommandWithArgs` or a script path. It recognises `-NonInteractive` and any abbreviation of it down to `-noni`, including after host parameters that take a value, such as `-ExecutionPolicy Bypass`. A `-NonInteractive` that comes after `-File`, `-Command` or a script path belongs to the script or command, so the function ignores it.

## Examples

### Example 1: Test the current session

```powershell
Get-OZOUserInteractive
```

```Output
True
```

This command returns `True` in a PowerShell console window.

### Example 2: Prompt only when the session can prompt

```powershell
If (Get-OZOUserInteractive) { $Answer = Get-OZOYesNo } Else { $Answer = "n" }
```

This command asks for an answer only when the session can prompt, and otherwise uses `n`.

### Example 3: A session started with NonInteractive

```powershell
powershell.exe -ExecutionPolicy Bypass -NonInteractive -Command "Import-Module OZO; Get-OZOUserInteractive"
```

```Output
False
```

This command starts Windows PowerShell with `-NonInteractive`, as a scheduled task often does, and the function returns `False`.

## Parameters

This function has no parameters, and it doesn't support the common parameters.

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Boolean

The function returns `True` if the session is user-interactive and otherwise `False`.

## Notes

- Before version 1.9.0, this function returned `True` in a session started with `-NonInteractive`.
- The function ignores any arguments, as earlier versions did.

## Related Links

- [Get-OZOYesNo](Get-OZOYesNo.md)
- [about_Pwsh](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_pwsh)
- [about_PowerShell_exe](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_powershell_exe)
