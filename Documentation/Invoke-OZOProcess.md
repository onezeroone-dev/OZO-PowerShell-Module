# Invoke-OZOProcess

Module: [OZO](../README.md)

Starts a program in this console, waits for it to finish and returns its exit code.

## Syntax

### Default (Default)

```Syntax
Invoke-OZOProcess
    [-FilePath] <String>
    [[-Arguments] <String>]
    [[-WorkingDirectory] <String>]
    [<CommonParameters>]
```

## Description

The `Invoke-OZOProcess` function starts a program with `System.Diagnostics.ProcessStartInfo`, without the shell, so the program shares this console and inherits this process's environment. It waits for the program to finish and returns its exit code. It throws when the program can't be started.

Unlike `Start-Process -Wait`, it never loses the exit code, and unlike `Start-Process -PassThru` in Windows PowerShell 5.1, it never returns an empty one.

## Examples

### Example 1: Run a system program and get its exit code

```powershell
Invoke-OZOProcess -FilePath (Join-Path -Path ([Environment]::GetFolderPath("System")) -ChildPath "gpupdate.exe") -Arguments "/force"
```

```Output
0
```

This command refreshes Group Policy and returns the exit code of `gpupdate.exe`.

### Example 2: Run a program from its own folder with a quoted argument

```powershell
Invoke-OZOProcess -FilePath "C:\Tools\tool.exe" -Arguments ((ConvertTo-OZOQuotedArgument -Value "C:\My Files\") + " /quiet") -WorkingDirectory "C:\Tools"
```

This command runs a tool from its own folder, passing a path that contains a space.

## Parameters

### -Arguments

Specifies the program's command line, quoted as the program expects (see `ConvertTo-OZOQuotedArgument`). The default is none.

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
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -FilePath

Specifies the program to start. Give its full path.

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

### -WorkingDirectory

Specifies the folder to start the program in. A relative path is resolved from the current PowerShell location. The default is this process's working folder.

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
| Position: | 2 |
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

### System.Int32

The function returns the program's exit code.

## Notes

- The function doesn't support `WhatIf`: wrap the call in the script's own `ShouldProcess` check where the program changes the computer.
- Give `FilePath` as a full path, built from `[Environment]::GetFolderPath` where possible: a bare name is looked up in folders such as the current folder, which someone else may be able to write to.
- The function throws a `System.ArgumentException` when `WorkingDirectory` isn't a file system folder.
- The child inherits this process's `PSModulePath` unchanged, so Windows PowerShell started this way from PowerShell 7 sees PowerShell 7's module folders.

## Related Links

- [ConvertTo-OZOQuotedArgument](ConvertTo-OZOQuotedArgument.md)
- [Invoke-OZOCapturedProcess](Invoke-OZOCapturedProcess.md)
- [ProcessStartInfo class (Microsoft .NET documentation)](https://learn.microsoft.com/dotnet/api/system.diagnostics.processstartinfo)
