# Test-OZOLocalAdministrator

Module: [OZO](../README.md)

Tests whether the session is running as an elevated local administrator.

## Syntax

### Default (Default)

```Syntax
Test-OZOLocalAdministrator
```

## Description

The `Test-OZOLocalAdministrator` function returns `True` if the current PowerShell session is running as an *elevated* local administrator and otherwise `False`.

It checks the session's access token, not group membership. Under User Account Control (UAC), a member of the local Administrators group gets `False` until they start PowerShell with **Run as administrator**. Use the function to check that a script has the rights it needs before it changes the system.

## Examples

### Example 1: Test the current session

```powershell
Test-OZOLocalAdministrator
```

```Output
True
```

This command returns `True` in a PowerShell session started with **Run as administrator**.

### Example 2: Stop a script that isn't elevated

```powershell
If (-not (Test-OZOLocalAdministrator)) { throw "Run this script as administrator." }
```

This command stops a script that isn't running elevated.

## Parameters

This function has no parameters, and it doesn't support the common parameters.

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Boolean

The function returns `True` if the session is elevated as a local administrator and otherwise `False`.

## Notes

- Earlier versions of this page said the function tests whether the user is a local administrator. The function has always tested elevation; only the description changed in version 1.9.0.
- The function ignores any arguments, as earlier versions did.

## Related Links

- [How User Account Control works](https://learn.microsoft.com/windows/security/application-security/application-control/user-account-control/how-it-works)
