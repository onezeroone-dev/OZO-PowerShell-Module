# Get-OZOYesNo

Module: [OZO](../README.md)

Prompts the user for a yes or no answer.

## Syntax

### Default (Default)

```Syntax
Get-OZOYesNo
```

## Description

The `Get-OZOYesNo` function shows the prompt `(Y/N):` and waits for an answer. It ignores empty or whitespace-only input, and any answer that doesn't start with y or n, and asks again. It returns the first letter of the answer in lower case, so `Yes` returns `y`.

If there is no more input to read, the function throws a `System.IO.EndOfStreamException` instead of asking again. That happens when standard input is redirected, for example from a file or another program, and ends before a valid answer.

## Examples

### Example 1: Ask for an answer

```powershell
Get-OZOYesNo
```

```Output
(Y/N): Yes
y
```

This command shows the prompt and returns `y` when the user types `Yes`.

### Example 2: Continue only when the user answers yes

```powershell
If ((Get-OZOYesNo) -eq "y") { Write-Output "Continuing." }
```

This command continues only when the user answers yes.

### Example 3: Prompt only when the session can prompt

```powershell
If (Get-OZOUserInteractive) { $Answer = Get-OZOYesNo } Else { $Answer = "n" }
```

This command asks for an answer only when the session can prompt, and otherwise uses `n`.

## Parameters

This function has no parameters, and it doesn't support the common parameters.

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.String

The function returns `y` or `n`.

## Notes

- Any answer whose first non-whitespace letter is y or n counts, so `yellow` returns `y`.
- Before version 1.9.0, the function asked again forever when standard input ended, using a full processor core.
- In a session started with `-NonInteractive`, the function throws the error that `Read-Host` throws: "PowerShell is in NonInteractive mode. Read and Prompt functionality is not available." Use `Get-OZOUserInteractive` to check first.
- The function ignores any arguments, as earlier versions did.

## Related Links

- [Get-OZOUserInteractive](Get-OZOUserInteractive.md)
- [Read-Host](https://learn.microsoft.com/powershell/module/microsoft.powershell.utility/read-host)
