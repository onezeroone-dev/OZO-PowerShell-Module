# Save-OZODownload

Module: [OZO](../README.md)

Downloads a file over https, streaming it to disk, with an optional progress bar and SHA-256 check.

## Syntax

### Default (Default)

```Syntax
Save-OZODownload
    [-Uri] <String>
    [-OutFile] <String>
    [[-Activity] <String>]
    [-ShowProgress]
    [-MaximumRedirection <Int32>]
    [-UserAgent <String>]
    [-ExpectedSha256 <String>]
    [-AllowCustomCertificateValidation]
    [<CommonParameters>]
```

## Description

The `Save-OZODownload` function downloads a URI to a file. It streams the body straight to the file, so a large download doesn't fill memory, and in Windows PowerShell 5.1 it is much faster than `Invoke-WebRequest -OutFile` with its progress bar. It returns nothing.

It follows redirects itself, at most `MaximumRedirection` of them, and refuses any address that isn't https, the first or a redirect, before requesting it. It throws on an HTTP error. It replaces any file at `OutFile`.

When the download fails, the server sent a length (`Content-Length`) and a different number of bytes arrived, or the file's hash doesn't match `ExpectedSha256`, the function deletes the file it wrote and throws.

## Examples

### Example 1: Download a file with a progress bar

```powershell
Save-OZODownload -Uri "https://example.com/files/tool.zip" -OutFile "C:\Temp\tool.zip" -ShowProgress
```

This command downloads `tool.zip` to `C:\Temp`, showing its progress.

### Example 2: Download a file and check its hash

```powershell
Save-OZODownload -Uri $Uri -OutFile $Partial -UserAgent "ExampleScript/1.0.0" -ExpectedSha256 $Sha256 -ErrorAction Stop
```

This command downloads a file and checks its SHA-256 hash. When the hash doesn't match, it throws and leaves no file.

## Parameters

### -Activity

Specifies the progress bar's activity text. The default is Downloading.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | Downloading |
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

### -AllowCustomCertificateValidation

Indicates that, in Windows PowerShell 5.1, the function downloads even when the session has replaced certificate checking with `[System.Net.ServicePointManager]::ServerCertificateValidationCallback`; the function then warns. Without this switch, it throws a `System.InvalidOperationException` before it connects to anything: a callback such as `{ $true }` accepts any certificate, so an attacker on the network could serve a different file. Use it only when you know what the callback checks. PowerShell 7 ignores the callback, so the switch has no effect there.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -ExpectedSha256

Specifies the SHA-256 hash that the downloaded file must have, as 64 hexadecimal characters in either case. The hash is computed while the file downloads.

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
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -MaximumRedirection

Specifies how many redirects to follow, from 0 to 100. The default is 10. A redirect beyond the limit throws.

#### Parameter properties

| | |
|---|---|
| Type: | Int32 |
| Default value: | 10 |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -OutFile

Specifies the file to write. A relative path is resolved from the current PowerShell location. It must be a file system path.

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
| Position: | 1 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -ShowProgress

Indicates that the function shows a progress bar, updated at most twice a second. Without it, the function writes no progress.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Uri

Specifies the https address to download.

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

### -UserAgent

Specifies the User-Agent header, such as `MyScript/1.2.0`; some servers, such as the GitHub API, refuse a request without one. The default is `OZO-PowerShell-Module/` followed by this module's version, which names no person or computer.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | OZO-PowerShell-Module/ and the module version |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### None

The function returns nothing.

## Notes

- The function doesn't support `WhatIf`: wrap the call in the script's own `ShouldProcess` check.
- There is no timeout, because a large file takes a long time.
- The error messages contain the addresses, so don't put secrets, such as tokens, in a URI.
- The file is written where `OutFile` leads, following any link in its path: choose a folder that only trusted accounts can change. Don't download straight into a folder that a less trusted account can change, such as a user's Downloads folder (see `Get-OZOUserDownloadsPath`); download to a folder that only administrators can change, then move the file.
- Download to a temporary name and rename the file once it is complete, so that an interrupted download is never mistaken for a whole one.

## Related Links

- [Get-OZOUserDownloadsPath](Get-OZOUserDownloadsPath.md)
- [Test-OZOMicrosoftSignature](Test-OZOMicrosoftSignature.md)
- [Invoke-WebRequest](https://learn.microsoft.com/powershell/module/microsoft.powershell.utility/invoke-webrequest)
