# Get-OZO8601Date

Module: [OZO](../README.md)

Gets the current local date, and optionally the time, as an ISO 8601-style string.

## Syntax

### Default (Default)

```Syntax
Get-OZO8601Date
    [-Pretty]
    [-Time]
    [<CommonParameters>]
```

## Description

The `Get-OZO8601Date` function returns the current local date as a sortable string, such as `20250215`, and optionally adds hyphens, the local time, or both. The four formats are:

| Parameters | Format | Example |
|---|---|---|
| None | `yyyyMMdd` | `20250215` |
| `Pretty` | `yyyy-MM-dd` | `2025-02-15` |
| `Time` | `yyyyMMddHHmmss` | `20250215171532` |
| `Pretty` and `Time` | `yyyy-MM-dd HH:mm:ss` | `2025-02-15 17:15:32` |

Time values use the 24-hour clock and don't include a time-zone offset. The result always uses the Gregorian calendar and these exact separators, whatever the current culture.

## Examples

### Example 1: Get the date

```powershell
Get-OZO8601Date
```

```Output
20250215
```

This command returns the current date in the compact form.

### Example 2: Get the date with hyphens

```powershell
Get-OZO8601Date -Pretty
```

```Output
2025-02-15
```

This command returns the current date with hyphens between the year, month and day.

### Example 3: Get the date and time

```powershell
Get-OZO8601Date -Time
```

```Output
20250215171532
```

This command returns the current date and time in the compact form.

### Example 4: Get a readable date and time

```powershell
Get-OZO8601Date -Pretty -Time
```

```Output
2025-02-15 17:15:32
```

This command returns the current date and time with hyphens, a space and colons.

### Example 5: Name a log file after the current date and time

```powershell
$LogPath = Join-Path -Path $Env:TEMP -ChildPath ("Report-" + (Get-OZO8601Date -Time) + ".log")
```

This command builds a log file name such as `Report-20250215171532.log`. Names in this form sort in date order.

## Parameters

### -Pretty

Indicates that the function adds hyphens to the date and, with the `Time` parameter, a space and colons to the time, for a more readable string.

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

### -Time

Indicates that the function adds the local time, in 24-hour form, to the date.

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

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.String

The function returns the date, or the date and time, as a string.

## Notes

- The result uses the invariant culture. Before version 1.9.0, it followed the current culture, so some cultures gave a different calendar year (for example, 2569 in Thai, th-TH) or a different time separator (for example, `21.00.44` in Finnish, fi-FI). On cultures such as English (United States), en-US, the output is unchanged.
- With `Pretty` and `Time`, the date and time are separated by a space rather than the letter `T` of strict ISO 8601.

## Related Links

- [Get-Date](https://learn.microsoft.com/powershell/module/microsoft.powershell.utility/get-date)
