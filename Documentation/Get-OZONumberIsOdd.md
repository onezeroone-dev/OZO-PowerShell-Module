# Get-OZONumberIsOdd

Module: [OZO](../README.md)

Tests whether a number is odd.

## Syntax

### Default (Default)

```Syntax
Get-OZONumberIsOdd
    [-Number] <Int32>
    [<CommonParameters>]
```

## Description

The `Get-OZONumberIsOdd` function returns `True` if a number is odd and `False` if it is even. It accepts numbers from the pipeline and returns one result for each.

## Examples

### Example 1: Test an odd number

```powershell
Get-OZONumberIsOdd -Number 5
```

```Output
True
```

This command returns `True`, because 5 is odd.

### Example 2: Test an even number

```powershell
Get-OZONumberIsOdd -Number 4
```

```Output
False
```

This command returns `False`, because 4 is even.

### Example 3: Test numbers from the pipeline

```powershell
1,2,3 | Get-OZONumberIsOdd
```

```Output
True
False
True
```

This command tests each number in turn.

## Parameters

### -Number

Specifies the number to test. A number that isn't whole is rounded to the nearest integer first.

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
| Value from pipeline: | True |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### System.Int32

You can pipe numbers to this function.

## Outputs

### System.Boolean

The function returns `True` for each odd number and `False` for each even number.

## Notes

- The number is converted to a 32-bit integer (`Int32`) before it is tested. A value halfway between two integers is rounded to the even one: 3.5 becomes 4 and 2.5 becomes 2, so both return `False`.
- Negative odd numbers, such as -3, return `True`.

## Related Links

- [about_Arithmetic_Operators](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_arithmetic_operators)
