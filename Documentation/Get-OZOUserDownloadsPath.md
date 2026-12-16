# Get-OZOUserDownloadsPath

Module: [OZO](../README.md)

Gets the Downloads folder in an account's profile, and refuses one that is a link.

## Syntax

### Default (Default)

```Syntax
Get-OZOUserDownloadsPath
    [-Sid] <String>
    [<CommonParameters>]
```

## Description

The `Get-OZOUserDownloadsPath` function finds an account's profile folder in `Win32_UserProfile` by its security identifier (SID), and returns the full path of the Downloads folder in it. It returns nothing when the account has no profile on this computer, the profile can't be read, or there is no Downloads folder (or Downloads is a file).

It refuses a Downloads folder that is a link of any kind (a symbolic link, a junction or another reparse point), or that can't be checked for one: it writes a non-terminating error and returns nothing, without looking inside the folder. An elevated script uses it to find the Downloads folder of the account signed in to the desktop (see `Get-OZODesktopUserSid`); a link in another account's folder could lead anywhere, such as to a system folder or another computer.

## Examples

### Example 1: Get an account's Downloads folder

```powershell
Get-OZOUserDownloadsPath -Sid "S-1-5-21-1004336348-1177238915-682003330-1001"
```

```Output
C:\Users\Alex\Downloads
```

This command returns the Downloads folder of the account with that SID.

### Example 2: Stop when the folder is refused

```powershell
Get-OZOUserDownloadsPath -Sid $Sid -ErrorAction Stop
```

This command throws when the folder is a link, so the script can refuse it with its own message. The error's `TargetObject` is the folder's path.

## Parameters

### -Sid

Specifies the account's SID: `S-1-` followed only by digits and hyphens, so it is safe in the CIM filter.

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
| Value from pipeline: | True |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### System.String

You can pipe SIDs to this function.

## Outputs

### System.String

The function returns the Downloads folder's full path.

## Notes

- Windows only; on another operating system the function throws a terminating error with the ID `OZOWindowsOnly`.
- The error for a link has the ID `OZODownloadsPathIsLink` and the category `SecurityError`; the error for a folder that can't be checked has the ID `OZODownloadsPathUnchecked`. Tell a refusal by these IDs: `-ErrorVariable` also collects errors that the function handles itself, such as a WMI failure, after which it returns nothing.
- Only the Downloads folder itself is checked, not the profile folder above it, and the check is made once. Someone who can change the folder can still replace it with a link afterwards, so check again just before writing anything sensitive.
- An elevated script shouldn't download straight into this folder (for example with `Save-OZODownload -OutFile`): the account can replace the folder with a link between the check and the write, or during the download. Download to a folder that only administrators can change, then move the file, checking the folder again just before the move.
- The function uses the Downloads folder in the profile folder, as File Explorer does unless the folder has been moved; a moved Downloads folder isn't followed.
- Why nothing was returned is written to the verbose stream.

## Related Links

- [Get-OZODesktopUserSid](Get-OZODesktopUserSid.md)
- [Save-OZODownload](Save-OZODownload.md)
