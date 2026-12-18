# Get-OZOPendingReboot

Module: [OZO](../README.md)

Gets whether Windows is waiting for a restart, and the signals that show it.

## Syntax

### Default (Default)

```Syntax
Get-OZOPendingReboot
    [<CommonParameters>]
```

## Description

The `Get-OZOPendingReboot` function checks three signals that a restart is pending, and returns an object with `RestartPending`, `Signals` and `PendingFileRename`. The signals are:

- `Component Based Servicing`: the Component Based Servicing `RebootPending` key exists.
- `Windows Update`: the Windows Update Agent reports that a restart is required or, when the agent can't be asked, the Windows Update `RebootRequired` key exists.
- `Computer rename`: the computer's pending name differs from its active name.

`RestartPending` is `True` when there is at least one signal. `PendingFileRename` is `True` when Windows has file operations waiting for a restart (`PendingFileRenameOperations`); ordinary installers leave these behind, so they aren't counted as a signal. The function only reads, and logs nothing.

## Examples

### Example 1: Check for a pending restart

```powershell
Get-OZOPendingReboot
```

```Output
RestartPending Signals          PendingFileRename
-------------- -------          -----------------
          True {Windows Update}             False
```

This command shows that Windows Update is waiting for a restart.

### Example 2: Ignore a pending computer rename

```powershell
@((Get-OZOPendingReboot).Signals | Where-Object { $_ -in "Component Based Servicing","Windows Update" }).Count -gt 0
```

This command returns `True` only for the servicing and update signals, ignoring a pending computer rename.

## Parameters

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Management.Automation.PSCustomObject

The function returns an object with `RestartPending` (Boolean), `Signals` (String[], empty when there are none) and `PendingFileRename` (Boolean).

## Notes

- Windows only; on another operating system the function throws a terminating error with the ID `OZOWindowsOnly`.
- The function also throws when a registry key that exists can't be read.
- Why the Windows Update Agent couldn't be asked is written to the verbose stream.

## Related Links

- [Test-OZOLocalAdministrator](Test-OZOLocalAdministrator.md)
