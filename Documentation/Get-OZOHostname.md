# Get-OZOHostname

Module: [OZO](../README.md)

Gets the host name from a fully qualified domain name, or the local computer name.

## Syntax

### Default (Default)

```Syntax
Get-OZOHostname
    [[-FQDN] <String>]
    [<CommonParameters>]
```

## Description

The `Get-OZOHostname` function returns the host name part of a fully qualified domain name (FQDN): the text before the first dot. It accepts FQDNs from the pipeline and returns one host name for each.

If you omit the FQDN, or it is empty, the function returns the local computer's NetBIOS name, from the `COMPUTERNAME` environment variable. The NetBIOS name is at most 15 characters long and usually in upper case, so it can differ from the computer's DNS host name.

## Examples

### Example 1: Get the host name from an FQDN

```powershell
Get-OZOHostname -FQDN "example.contoso.com"
```

```Output
example
```

This command returns the host name part of `example.contoso.com`.

### Example 2: Get the local computer name

```powershell
Get-OZOHostname
```

```Output
DESKTOP-OZO80202
```

This command returns the local computer's NetBIOS name.

### Example 3: Get host names from the pipeline

```powershell
"web1.contoso.com","web2.contoso.com" | Get-OZOHostname
```

```Output
web1
web2
```

This command returns the host name part of each FQDN.

## Parameters

### -FQDN

Specifies the fully qualified domain name (FQDN) to take the host name from. If you omit it, the function returns the local computer name.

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
| Mandatory: | False |
| Value from pipeline: | True |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### System.String

You can pipe a fully qualified domain name to this function.

## Outputs

### System.String

The function returns one host name for each FQDN.

## Notes

- The function doesn't check that the FQDN is valid or look it up in DNS. It returns whatever comes before the first dot, so an IP address such as `10.1.2.3` returns `10`, and a name without a dot is returned unchanged.
- Without an FQDN, the result is the NetBIOS name, not the DNS host name. To get the DNS host name, use `[System.Net.Dns]::GetHostName()`.

## Related Links

- [about_Environment_Variables](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_environment_variables)
