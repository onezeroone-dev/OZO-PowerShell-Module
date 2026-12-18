# Resolve-OZOAccountName

Module: [OZO](../README.md)

Translates a security identifier (SID) to an account name, or returns the SID when it can't.

## Syntax

### Default (Default)

```Syntax
Resolve-OZOAccountName
    [-Sid] <String>
    [<CommonParameters>]
```

## Description

The `Resolve-OZOAccountName` function returns the account name for a security identifier (SID) in the form `DOMAIN\name` (for a local account, `COMPUTER\name`). When the SID isn't well formed, or Windows can't translate it (for example, a deleted account or an unreachable domain), it returns the text it was given, so a message can always name the account somehow. It never throws.

## Examples

### Example 1: Translate a well-known SID

```powershell
Resolve-OZOAccountName -Sid "S-1-5-32-544"
```

```Output
BUILTIN\Administrators
```

This command returns the name of the local Administrators group, in the language of Windows.

### Example 2: Translate a SID that has no account

```powershell
"S-1-5-21-1-2-3-4999" | Resolve-OZOAccountName
```

```Output
S-1-5-21-1-2-3-4999
```

This command returns the SID itself, because no such account exists.

## Parameters

### -Sid

Specifies the SID, such as `S-1-5-18`. An empty string is returned as it is.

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

The function returns the account name, or the SID.

## Notes

- Translating a domain SID can ask a domain controller, which takes time when it is unreachable.
- Account names are in the language of Windows; `NT AUTHORITY\SYSTEM`, for example, is translated.
- Why a SID wasn't translated is written to the verbose stream.

## Related Links

- [Get-OZODesktopUserSid](Get-OZODesktopUserSid.md)
- [SecurityIdentifier.Translate method (Microsoft .NET documentation)](https://learn.microsoft.com/dotnet/api/system.security.principal.securityidentifier.translate)
