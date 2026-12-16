# Test-OZOMicrosoftSignature

Module: [OZO](../README.md)

Tests whether a file has a valid Authenticode signature from Microsoft Corporation.

## Syntax

### Default (Default)

```Syntax
Test-OZOMicrosoftSignature
    [-Path] <String>
    [[-CommonName] <String[]>]
    [<CommonParameters>]
```

## Description

The `Test-OZOMicrosoftSignature` function returns an object with `Valid` and `Reason`. `Valid` is `True` only when all of these are true:

- The file's Authenticode signature is Valid: the signature and its certificate chain are trusted on this computer.
- The signing certificate's subject has a common name (CN) in `CommonName` and the organization (O) Microsoft Corporation.
- The certificate was issued by a certificate authority whose organization is Microsoft Corporation.

Otherwise `Valid` is `False` and `Reason` says why, in words that fit after "because": for example, "its Authenticode signature is NotSigned." `Reason` is empty when `Valid` is `True`.

## Examples

### Example 1: Check a Microsoft program

```powershell
Test-OZOMicrosoftSignature -Path "C:\Program Files\PowerShell\7\pwsh.exe"
```

```Output
Valid Reason
----- ------
 True
```

This command confirms that `pwsh.exe` is signed by Microsoft Corporation.

### Example 2: Refuse an installer that isn't signed by Microsoft

```powershell
$Check = Test-OZOMicrosoftSignature -Path $Installer
If ($Check.Valid -eq $false) { throw ("Refusing to run the installer, because " + $Check.Reason) }
```

This command stops, giving the reason, when the installer isn't signed by Microsoft Corporation.

### Example 3: Accept another Microsoft signer

```powershell
Test-OZOMicrosoftSignature -Path $SignTool -CommonName "Microsoft Corporation","Microsoft Windows Kits Publisher"
```

This command also accepts the signer of the Windows SDK's tools.

## Parameters

### -CommonName

Specifies the signer common names (CN) to accept, compared whole and without regard to case. The default is Microsoft Corporation, which signs most Microsoft downloads, such as the Windows ADK and PowerShell 7. Windows' own files are signed by Microsoft Windows (and usually through a catalog), and the Windows SDK's `signtool.exe` by Microsoft Windows Kits Publisher.

#### Parameter properties

| | |
|---|---|
| Type: | String[] |
| Default value: | Microsoft Corporation |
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

### -Path

Specifies the file. Wildcards aren't expanded.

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

### System.Management.Automation.PSCustomObject

The function returns an object with `Valid` (Boolean) and `Reason` (String).

## Notes

- Windows only; on another operating system the function throws a terminating error with the ID `OZOWindowsOnly`.
- A file that doesn't exist, or whose signature can't be read, returns `Valid` `False`; it doesn't throw.
- The names are read from the certificate's encoded subject and issuer, not from their text, where a quoted value could look like another attribute. The subject must have exactly one CN and one O, and the issuer exactly one O.
- The check is only as good as the trust in this computer's root certificates: a root certificate added by someone else could make a forged signature Valid.
- The check is made once. Check the file again, or first copy it somewhere only administrators can change, if someone else could replace it before it runs.

## Related Links

- [Test-OZOModuleSignature](Test-OZOModuleSignature.md)
- [Save-OZODownload](Save-OZODownload.md)
- [Get-AuthenticodeSignature](https://learn.microsoft.com/powershell/module/microsoft.powershell.security/get-authenticodesignature)
