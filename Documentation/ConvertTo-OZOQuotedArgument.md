# ConvertTo-OZOQuotedArgument

Module: [OZO](../README.md)

Quotes a command-line argument so that a Windows program reads it back unchanged.

## Syntax

### Default (Default)

```Syntax
ConvertTo-OZOQuotedArgument
    [-Value] <String>
    [<CommonParameters>]
```

## Description

The `ConvertTo-OZOQuotedArgument` function returns an argument in double quotes, escaped by the rules that `CommandLineToArgvW`, the Microsoft C runtime and .NET use to split a command line into arguments. The backslashes before a double quote are doubled and the quote is escaped with a backslash, and the backslashes at the end are doubled so they don't escape the closing quote. Other backslashes are left alone.

Join the quoted arguments with spaces to build a command line for `Invoke-OZOProcess` or `System.Diagnostics.ProcessStartInfo`.

## Examples

### Example 1: Quote a folder path that ends with a backslash

```powershell
ConvertTo-OZOQuotedArgument -Value 'C:\Program Files\Example\'
```

```Output
"C:\Program Files\Example\\"
```

This command quotes the path and doubles the trailing backslash, so it doesn't escape the closing quote.

### Example 2: Quote arguments from the pipeline

```powershell
'Say "hi"', 'plain' | ConvertTo-OZOQuotedArgument
```

```Output
"Say \"hi\""
"plain"
```

This command quotes each argument, escaping the double quotes inside the first.

## Parameters

### -Value

Specifies the argument to quote. An empty string is quoted as `""`. The argument can't contain a NUL character.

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

You can pipe arguments to this function.

## Outputs

### System.String

The function returns each argument quoted.

## Notes

- The quoting suits programs that split their command line by these rules, such as `powershell.exe`, `pwsh.exe` and most programs built with Microsoft C or .NET.
- It doesn't protect an argument from `cmd.exe`, which gives characters such as `&`, `|`, `<`, `>`, `^` and `%` their own meanings. Never pass the result to `cmd.exe /c`.
- Quoting keeps an argument whole, but the program still decides what the argument means. For example, `powershell.exe -File` reads an argument that starts with a dash as a parameter name.

## Related Links

- [Invoke-OZOProcess](Invoke-OZOProcess.md)
- [Get-OZORelaunchArgument](Get-OZORelaunchArgument.md)
- [Parsing C command-line arguments (Microsoft C++ documentation)](https://learn.microsoft.com/cpp/c-language/parsing-c-command-line-arguments)
