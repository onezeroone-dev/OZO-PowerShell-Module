# New-OZOSecurePassword

Module: [OZO](../README.md)

Generates a random password.

## Syntax

### Default (Default)

```Syntax
New-OZOSecurePassword
    [[-CharacterCount] <Int16>]
    [[-SpecialsCount] <Int16>]
    [-RequireEachClass]
    [-AsSecureString]
    [<CommonParameters>]
```

## Description

The `New-OZOSecurePassword` function returns a randomly generated password with the length and number of special characters you specify.

**By default, the password is returned as plain text** (a `System.String`), which stays in memory and can end up in logs or transcripts. Use `AsSecureString` to get a read-only `System.Security.SecureString` instead, built without creating a plain-text string.

Characters are drawn with a cryptographically secure random-number generator. Letters and digits come from `A-Z`, `a-z` and `0-9`; special characters come from `!@#$%^&*()-_=+[]{};:,.?/`. The characters are then shuffled, so the special characters can be anywhere in the password.

## Examples

### Example 1: Generate a password with the default settings

```powershell
(New-OZOSecurePassword).Length
```

```Output
16
```

This command generates a 16-character password with 2 special characters and returns its length.

### Example 2: Generate a long password with more special characters

```powershell
(New-OZOSecurePassword -CharacterCount 64 -SpecialsCount 16).Length
```

```Output
64
```

This command generates a 64-character password with 16 special characters and returns its length.

### Example 3: Generate a complex password as a SecureString

```powershell
New-OZOSecurePassword -CharacterCount 20 -RequireEachClass -AsSecureString
```

```Output
System.Security.SecureString
```

This command generates a 20-character password with at least one uppercase letter, one lowercase letter and one digit, and returns it as a read-only `SecureString`.

## Parameters

### -AsSecureString

Indicates that the function returns the password as a read-only `SecureString` instead of plain text.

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

### -CharacterCount

Specifies the number of characters in the password, from 2 to 32767. The default is 16.

#### Parameter properties

| | |
|---|---|
| Type: | Int16 |
| Default value: | 16 |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 0 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -RequireEachClass

Indicates that the password contains at least one uppercase letter, one lowercase letter and one digit. It needs at least three characters that aren't special characters (`CharacterCount` minus `SpecialsCount`).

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

### -SpecialsCount

Specifies the number of special characters in the password, from 0 to `CharacterCount`. The default is 2.

#### Parameter properties

| | |
|---|---|
| Type: | Int16 |
| Default value: | 2 |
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

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.String

By default, the function returns the password as plain text.

### System.Security.SecureString

When you use the `AsSecureString` parameter, the function returns a read-only `SecureString`.

## Notes

- Without `RequireEachClass`, a password can lack a character class. For example, about 6 percent of 16-character passwords with no special characters have no digit.
- With `RequireEachClass`, a password that lacks a class is discarded and generated again, so every acceptable password stays equally likely. The password then meets the character requirement of the Active Directory password complexity rule (three of its five character categories). That rule also rejects a password that contains the user's account name or full name, and the minimum length is a separate policy, so choose `CharacterCount` to match your domain's policy.
- If `SpecialsCount` is greater than `CharacterCount`, or `RequireEachClass` leaves fewer than three other characters, the function throws a `System.ArgumentOutOfRangeException`.
- `RequireEachClass` and `AsSecureString` were added in version 1.9.0.

## Related Links

- [Get-OZOSecureRandomIndex](Get-OZOSecureRandomIndex.md)
- [ConvertFrom-SecureString](https://learn.microsoft.com/powershell/module/microsoft.powershell.security/convertfrom-securestring)
