# Test-OZOModuleSignature

Module: [OZO](../README.md)

Tests the Authenticode signature of every code file in a module folder against the certificates you trust.

## Syntax

### Default (Default)

```Syntax
Test-OZOModuleSignature
    [-Path] <String>
    [-Thumbprint] <String[]>
    [[-RequiredFile] <String[]>]
    [<CommonParameters>]
```

## Description

The `Test-OZOModuleSignature` function returns one object, with `Result`, `Path` and `Detail`, for each code file, each link and each missing required file in the folder and its subfolders, hidden items included. `Result` is Pass or Fail.

A code file (`.ps1`, `.psm1`, `.psd1`, `.ps1xml`, `.cdxml`, `.cat`, `.dll` or `.exe`) passes only when its Authenticode signature is Valid, carries a timestamp, and was made by a certificate whose thumbprint is in `Thumbprint`. A link or junction fails, the folder itself included, and so does a required file that is missing. Other files, such as help and settings XML, aren't code that PowerShell loads, so they aren't checked.

## Examples

### Example 1: List only the failures

```powershell
Test-OZOModuleSignature -Path $Folder -Thumbprint $Thumbprints -RequiredFile "OZO.psd1","OZO.psm1" | Where-Object { $_.Result -eq "Fail" }
```

This command returns only the failures. Nothing means every code file passed and the required files are there.

## Parameters

### -Path

Specifies the module's version folder, such as `C:\Program Files\WindowsPowerShell\Modules\OZO\1.10.0`.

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

### -RequiredFile

Specifies the names of the files that must be in the folder, such as `OZO.psd1`. The default is none.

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
| Position: | 2 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Thumbprint

Specifies the SHA1 thumbprints of the signing certificates to accept. The comparison ignores case.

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
| Position: | 1 |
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

The function returns objects with `Result` (Pass or Fail), `Path` and `Detail`.

## Notes

- Windows only; on another operating system the function throws a terminating error with the ID `OZOWindowsOnly`.
- The function throws when the folder can't be listed.
- A folder with no code files returns nothing unless `RequiredFile` names some, so check for the files you expect.
- The function doesn't check the folders above `Path` for links.
- Use the result before anything loads the module, and keep the folder where only administrators can change it, because a file checked here can be replaced afterwards.

## Related Links

- [Verified upgrade across the code-signing certificate change](Verified-Upgrade.md)
- [Test-OZOMicrosoftSignature](Test-OZOMicrosoftSignature.md)
- [Get-AuthenticodeSignature](https://learn.microsoft.com/powershell/module/microsoft.powershell.security/get-authenticodesignature)
