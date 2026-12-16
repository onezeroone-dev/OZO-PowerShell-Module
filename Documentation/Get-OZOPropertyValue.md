# Get-OZOPropertyValue

Module: [OZO](../README.md)

Gets the value of an object's property, or $null when the object or the property doesn't exist.

## Syntax

### Default (Default)

```Syntax
Get-OZOPropertyValue
    [-InputObject] <Object>
    [-Name] <String>
    [<CommonParameters>]
```

## Description

The `Get-OZOPropertyValue` function returns the value of the named property of an object, without failing under `Set-StrictMode` when the property is missing. It returns `$null` when the object is `$null` or has no property with that name.

A collection value is returned whole, as one object, so a property that holds one item or none still holds an array. The function can be called from a class method in a script that requires this module.

## Examples

### Example 1: Get a property of a CIM instance

```powershell
Get-OZOPropertyValue -InputObject (Get-CimInstance -ClassName Win32_OperatingSystem) -Name "Caption"
```

```Output
Microsoft Windows 11 Pro
```

This command returns the operating system's name.

### Example 2: Read a missing property under Set-StrictMode

```powershell
Set-StrictMode -Version Latest
Get-OZOPropertyValue -InputObject ([PSCustomObject]@{ Name = "x" }) -Name "Missing"
```

This command returns `$null` rather than throwing.

## Parameters

### -InputObject

Specifies the object. It can be `$null`.

#### Parameter properties

| | |
|---|---|
| Type: | Object |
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

### -Name

Specifies the property's name. The name isn't case-sensitive.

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

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Object

The function returns the property's value, or `$null`.

## Notes

- The function reads properties, not keys: for a hashtable, `Name` names a property of the hashtable itself, such as `Count`, and a key is not found.
- A computed property whose getter throws also returns `$null`, because PowerShell hides errors from property getters, so `$null` can mean an error as well as a missing property.

## Related Links

- [Set-StrictMode](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/set-strictmode)
