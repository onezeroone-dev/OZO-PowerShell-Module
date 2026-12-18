# Get-OZODesktopUserSid

Module: [OZO](../README.md)

Gets the security identifiers (SIDs) of the accounts that Windows' own File Explorer runs as in this session.

## Syntax

### Default (Default)

```Syntax
Get-OZODesktopUserSid
    [<CommonParameters>]
```

## Description

The `Get-OZODesktopUserSid` function returns the security identifier (SID) of each account that runs Windows' own File Explorer (`explorer.exe` in the Windows folder) in this process's session, each SID once. An elevated script uses it to find the account signed in to the desktop, which may not be the account running the script.

The function never guesses. It returns nothing when no File Explorer runs, when the processes can't be listed, or when the owner of any one of them can't be read or isn't a well-formed SID. A program named `explorer.exe` in another folder is ignored, so it can't pose as the desktop. Each SID is `S-1-` followed only by digits and hyphens, so it is safe to put in a CIM or WMI filter.

## Examples

### Example 1: Get the desktop account's SID

```powershell
$Sids = @(Get-OZODesktopUserSid)
```

This command gets the desktop accounts' SIDs as an array. `$Sids.Count` is 0 when the desktop account is unknown, 1 when it is known, and more than 1 when File Explorer runs as several accounts.

## Parameters

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.String

The function returns each SID.

## Notes

- Windows only; on another operating system the function throws a terminating error with the ID `OZOWindowsOnly`.
- Wrap the call in `@()` to count the SIDs safely under `Set-StrictMode`.
- When File Explorer runs as several accounts, don't pick one: the SID decides whose files an elevated script trusts.
- It reads the owners with `Invoke-CimMethod` with `WhatIf` and `Confirm` turned off, because it only reads, and a script run with `-WhatIf` must find the same account as a real run.
- The reason for returning nothing is written to the verbose stream.

## Related Links

- [Get-OZOUserDownloadsPath](Get-OZOUserDownloadsPath.md)
- [Resolve-OZOAccountName](Resolve-OZOAccountName.md)
- [GetOwnerSid method of the Win32_Process class (Microsoft documentation)](https://learn.microsoft.com/windows/win32/cimwin32prov/getownersid-method-in-class-win32-process)
