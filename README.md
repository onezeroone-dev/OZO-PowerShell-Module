# OZO PowerShell Module

OZO is a PowerShell module of small, general-purpose helper functions that don't belong in a more specific One Zero One module. Its functions format dates, generate passwords, send email, prompt for yes or no answers, and check the session: whether it is 64-bit, user-interactive, or running as an elevated administrator. Since version 1.10.0 they also run programs and relaunch scripts in 64-bit Windows PowerShell, download files over https only, check Authenticode signatures, find a pending restart, and identify the account signed in to the desktop. It's aimed at Windows administrators and script authors, and several other One Zero One modules and scripts depend on it.

## Prerequisites

- Windows. The module uses Windows-only features, such as the `COMPUTERNAME` environment variable and Windows security principals, so it isn't supported on Linux or macOS.
- Windows PowerShell 5.1 or PowerShell 7. The unit tests are run in both.
- To run the tests: Pester 5.5 or later.

## Installation

The module is published to the [PowerShell Gallery](https://learn.microsoft.com/powershell/gallery/overview). Make sure your system is set up to use the PowerShell Gallery, then, in an elevated (Administrator) PowerShell session, run:

```powershell
Install-Module -Name OZO
```

To install it for your account only, without elevation, add `-Scope CurrentUser`.

Upgrading from version 1.7.0 or earlier, which was signed with an older code-signing certificate, needs an extra step: follow [Verified upgrade across the code-signing certificate change](Documentation/Verified-Upgrade.md). The [upgrading notes in the change log](CHANGELOG.md#upgrading-from-version-170-or-earlier) explain why.

## Getting started

Import the module to make its functions available in your script or console:

```powershell
Import-Module -Name OZO
```

Then, for example, generate a 20-character password that contains at least one uppercase letter, one lowercase letter and one digit, as a SecureString:

```powershell
$Password = New-OZOSecurePassword -CharacterCount 20 -RequireEachClass -AsSecureString
```

Use `Get-Help <function name> -Full` for the full help in the console.

## Functions

| Function | Description |
|----------|-------------|
| [ConvertTo-OZOQuotedArgument](Documentation/ConvertTo-OZOQuotedArgument.md) | Quotes a command-line argument so that a Windows program reads it back unchanged. |
| [Get-OZO64BitPowerShell](Documentation/Get-OZO64BitPowerShell.md) | Tests whether the PowerShell process is 64-bit. |
| [Get-OZO8601Date](Documentation/Get-OZO8601Date.md) | Gets the current local date, and optionally the time, as an ISO 8601-style string. |
| [Get-OZODesktopUserSid](Documentation/Get-OZODesktopUserSid.md) | Gets the security identifiers (SIDs) of the accounts that Windows' own File Explorer runs as in this session. |
| [Get-OZOHostname](Documentation/Get-OZOHostname.md) | Gets the host name from a fully qualified domain name, or the local computer name. |
| [Get-OZONumberIsOdd](Documentation/Get-OZONumberIsOdd.md) | Tests whether a number is odd. |
| [Get-OZOPendingReboot](Documentation/Get-OZOPendingReboot.md) | Gets whether Windows is waiting for a restart, and the signals that show it. |
| [Get-OZOPropertyValue](Documentation/Get-OZOPropertyValue.md) | Gets the value of an object's property, or $null when the object or the property doesn't exist. |
| [Get-OZORelaunchArgument](Documentation/Get-OZORelaunchArgument.md) | Builds the command line that runs a script again in Windows PowerShell with the same parameters. |
| [Get-OZOSecureRandomIndex](Documentation/Get-OZOSecureRandomIndex.md) | Gets a cryptographically secure random integer from zero up to, but not including, an upper bound. |
| [Get-OZOUserDownloadsPath](Documentation/Get-OZOUserDownloadsPath.md) | Gets the Downloads folder in an account's profile, and refuses one that is a link. |
| [Get-OZOUserInteractive](Documentation/Get-OZOUserInteractive.md) | Tests whether the PowerShell session is user-interactive. |
| [Get-OZOYesNo](Documentation/Get-OZOYesNo.md) | Prompts the user for a yes or no answer. |
| [Invoke-OZO64BitRelaunch](Documentation/Invoke-OZO64BitRelaunch.md) | Runs a script again in 64-bit Windows PowerShell and returns that run's exit code and the messages to log. |
| [Invoke-OZOProcess](Documentation/Invoke-OZOProcess.md) | Starts a program in this console, waits for it to finish and returns its exit code. |
| [New-OZOSecurePassword](Documentation/New-OZOSecurePassword.md) | Generates a random password. |
| [Resolve-OZOAccountName](Documentation/Resolve-OZOAccountName.md) | Translates a security identifier (SID) to an account name, or returns the SID when it can't. |
| [Save-OZODownload](Documentation/Save-OZODownload.md) | Downloads a file over https, streaming it to disk, with an optional progress bar and SHA-256 check. |
| [Send-OZOMail](Documentation/Send-OZOMail.md) | Sends an email message through an SMTP server. |
| [Test-OZOLocalAdministrator](Documentation/Test-OZOLocalAdministrator.md) | Tests whether the session is running as an elevated local administrator. |
| [Test-OZOMicrosoftSignature](Documentation/Test-OZOMicrosoftSignature.md) | Tests whether a file has a valid Authenticode signature from Microsoft Corporation. |
| [Test-OZOModuleSignature](Documentation/Test-OZOModuleSignature.md) | Tests the Authenticode signature of every code file in a module folder against the certificates you trust. |
| [Test-OZOProcessScript](Documentation/Test-OZOProcessScript.md) | Tests whether this PowerShell process was started to run a script with -File, and not with -NoExit. |
| [Test-OZOWow64Process](Documentation/Test-OZOWow64Process.md) | Tests whether this is a 32-bit process on 64-bit Windows. |

Two defaults to know about:

- `Send-OZOMail` uses an unencrypted, unauthenticated relay on port 25 unless you add `-UseSsl` (and, to sign in, `-Credential`). See the [Send-OZOMail documentation](Documentation/Send-OZOMail.md).
- `New-OZOSecurePassword` returns the password as plain text unless you add `-AsSecureString`.

## Testing

The unit tests use Pester 5.5 or later. They mock everything outside the module, so they need no mail server or administrator rights, and they never send mail. From the repository root, run them in PowerShell 7:

```powershell
pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
```

and in Windows PowerShell 5.1:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
```

The script exits with 0 when every test passes, and otherwise with the number of failures. Tests tagged `KnownIssue` cover open problems that are expected to fail, and are left out by default. To run them too, add `-IncludeKnownIssues`:

```powershell
pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1 -IncludeKnownIssues
```

## Change log

The [OZO change log](CHANGELOG.md) lists the changes in each version.

## Security

To report a security problem, follow the [OZO security policy](SECURITY.md).

## License
Copyright (C) 2024-2026 Andy Lievertz.

This module is free software, released under the [GNU General Public License, version 2 only (GPL-2.0-only)](LICENSE). It comes with no warranty, to the extent permitted by law; see sections 11 and 12 of the licence.

## Trademarks
Microsoft, Active Directory, PowerShell, Visual Studio Code and Windows are trademarks of the Microsoft group of companies. Claude and Claude Code are trademarks of Anthropic. GitHub and GitHub Copilot are trademarks of GitHub, Inc. This project isn't affiliated with, sponsored by or endorsed by any of these organisations; their names are used only to identify the software that the module works with or was built with.

## Acknowledgements
Special thanks to my employer, [Sonic Healthcare USA](https://sonichealthcareusa.com), who supports the growth of my PowerShell skillset and enables me to contribute portions of my work product to the PowerShell community.

The maintainer wrote versions 1.0.0 to 1.7.0 of this module, and version 1.8.0 with help from GitHub Copilot in Visual Studio Code; Copilot collaborated on that version's code reviews, bug fixes, secure password generation and documentation improvements.

Versions 1.9.0 and 1.10.0 were developed with Claude (Anthropic) through Claude Code, working as a consultant alongside the agents Pshelly (PowerShell review, tests and code changes, including the functions added in 1.10.0, adapted from other OZO scripts), Commela (comments and documentation), PaulBlart (security reviews), Lawra (licensing review), Linny (the mail relay for the live encryption tests) and Contesta (test audits and the live encryption tests). The consultant and the agents are all Claude, run with different instructions. The maintainer directed and reviewed all of this work and remains responsible for it.
