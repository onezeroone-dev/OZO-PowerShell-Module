# Get-OZO64BitPowerShell

Module: [OZO](../README.md)

Tests whether the PowerShell process is 64-bit.

## Syntax

### Default (Default)

```Syntax
Get-OZO64BitPowerShell
```

## Description

The `Get-OZO64BitPowerShell` function returns `True` if the current PowerShell process is 64-bit and `False` if it is 32-bit.

## Examples

### Example 1: Test the current PowerShell process

```powershell
Get-OZO64BitPowerShell
```

```Output
True
```

This command returns `True` in a 64-bit PowerShell process, such as the default PowerShell on 64-bit Windows.

## Parameters

This function has no parameters, and it doesn't support the common parameters.

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Boolean

The function returns `True` if the process is 64-bit and otherwise `False`.

## Notes

- The function ignores any arguments, as earlier versions did.
- On 64-bit Windows, the 32-bit Windows PowerShell is in `C:\Windows\SysWOW64\WindowsPowerShell\v1.0`, and this function returns `False` there.

## Related Links

- [Environment.Is64BitProcess property (Microsoft .NET documentation)](https://learn.microsoft.com/dotnet/api/system.environment.is64bitprocess)
