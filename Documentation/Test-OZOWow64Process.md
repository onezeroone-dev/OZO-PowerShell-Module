# Test-OZOWow64Process

Module: [OZO](../README.md)

Tests whether this is a 32-bit process on 64-bit Windows.

## Syntax

### Default (Default)

```Syntax
Test-OZOWow64Process
    [<CommonParameters>]
```

## Description

The `Test-OZOWow64Process` function returns `True` when Windows is 64-bit and this PowerShell process is 32-bit (running under WOW64, the subsystem that runs 32-bit programs on 64-bit Windows), and otherwise `False`. A script that needs 64-bit PowerShell uses it to decide whether to run again with `Invoke-OZO64BitRelaunch`.

## Examples

### Example 1: Test the current PowerShell process

```powershell
Test-OZOWow64Process
```

```Output
False
```

This command returns `False` in 64-bit PowerShell or on 32-bit Windows, and `True` in 32-bit Windows PowerShell (under SysWOW64) on 64-bit Windows.

## Parameters

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Boolean

The function returns `True` for a 32-bit process on 64-bit Windows and otherwise `False`.

## Notes

- This isn't the opposite of `Get-OZO64BitPowerShell`: on 32-bit Windows, both return `False`.

## Related Links

- [Invoke-OZO64BitRelaunch](Invoke-OZO64BitRelaunch.md)
- [Get-OZO64BitPowerShell](Get-OZO64BitPowerShell.md)
- [Running 32-bit applications (Microsoft documentation)](https://learn.microsoft.com/windows/win32/winprog64/running-32-bit-applications)
