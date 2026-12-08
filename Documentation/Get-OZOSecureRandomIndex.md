# Get-OZOSecureRandomIndex

Module: [OZO](../README.md)

Gets a cryptographically secure random integer from zero up to, but not including, an upper bound.

## Syntax

### Default (Default)

```Syntax
Get-OZOSecureRandomIndex
    [-UpperBound] <Int32>
    [-Generator] <RandomNumberGenerator>
    [<CommonParameters>]
```

## Description

The `Get-OZOSecureRandomIndex` function returns an unbiased, cryptographically secure random integer from zero up to, but not including, the upper bound you specify. `New-OZOSecurePassword` uses it to pick each character.

The function reads 32-bit values from the generator you supply and discards any value at or above the largest multiple of the upper bound. That way every result is equally likely: there is no modulo bias, the slight preference for small numbers that comes from simply taking the remainder.

## Examples

### Example 1: Get a random integer from 0 to 9

```powershell
$Generator = [System.Security.Cryptography.RandomNumberGenerator]::Create()
Get-OZOSecureRandomIndex -UpperBound 10 -Generator $Generator
$Generator.Dispose()
```

```Output
4
```

The first command creates a generator. The second returns a random integer from 0 to 9. The third disposes of the generator.

### Example 2: Pick a random item from a list

```powershell
$Colours = "red","green","blue"
$Generator = [System.Security.Cryptography.RandomNumberGenerator]::Create()
Try {
    $Colours[(Get-OZOSecureRandomIndex -UpperBound $Colours.Count -Generator $Generator)]
} Finally {
    $Generator.Dispose()
}
```

This command picks one item from the list at random, and disposes of the generator even if an error occurs.

## Parameters

### -Generator

Specifies the `System.Security.Cryptography.RandomNumberGenerator` object that supplies the random bytes. The caller creates it and disposes of it.

#### Parameter properties

| | |
|---|---|
| Type: | RandomNumberGenerator |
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

### -UpperBound

Specifies the exclusive upper bound for the returned integer, from 1 to 32767.

#### Parameter properties

| | |
|---|---|
| Type: | Int32 |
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

### System.Int32

The function returns an integer from zero to one less than `UpperBound`.

## Notes

- The function is exported mainly as a helper for `New-OZOSecurePassword`, and it stays exported so that existing callers keep working.

## Related Links

- [New-OZOSecurePassword](New-OZOSecurePassword.md)
- [RandomNumberGenerator class (Microsoft .NET documentation)](https://learn.microsoft.com/dotnet/api/system.security.cryptography.randomnumbergenerator)
