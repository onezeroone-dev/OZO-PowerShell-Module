# Get-OZOUserInteractive
This function is part of the [OZO PowerShell Module](https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/README.md).

## Description
Returns _True_ if the PowerShell session is user-interactive and otherwise _False_. A session is not user-interactive when the process isn't interactive (for example, a service or a scheduled task that runs whether or not a user is logged on), or when PowerShell was started with `-NonInteractive`, where prompts such as `Read-Host` fail. Before version 1.8.1, this function returned _True_ in a `-NonInteractive` session.

## Syntax
```
Get-OZOUserInteractive
```

## Parameters
None.

## Examples
`````powershell
Get-OZOUserInteractive
True
`````

## Outputs
`System.Boolean`
