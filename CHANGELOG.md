# OZO PowerShell Module Change Log

## Upgrading from version 1.7.0 or earlier
Version 1.8.0 and later are signed with a new code-signing certificate, `CN=Lievertz Andrew Hubert` (issued by Sectigo). Version 1.7.0 and earlier were signed with `CN=Andrew Lievertz` (issued by SSL.com); that certificate expired on 2025-11-16, but its signatures stay valid through their timestamps.

Versions signed with the new certificate can't be installed over older ones with `Install-Module` or `Update-Module`: the error says the Authenticode issuer of the new version doesn't match the installed one (for OZOLogger 1.2.0, that it "is not catalog signed"). This is PowerShellGet's guard against another publisher taking over a module. Follow [Verified upgrade](Documentation/Verified-Upgrade.md): it saves the module and its dependencies, checks every file's signature against the certificate thumbprints, and installs exactly the files it checked. If you already installed a new version another way, its steps 1 and 4 check what you installed.

## Versions
|Date|Version|Comment|
|----|-------|-------|
|2026-Dec-08|1.9.1|Republished with every file signed; no change to the module's code. Version 1.9.0 reached the PowerShell Gallery with an unsigned manifest (`OZO.psd1`), so the [Verified upgrade](Documentation/Verified-Upgrade.md) check now accepts that one file by its SHA256 hash. A test of `Test-OZOLocalAdministrator` now fails, instead of passing silently, when `whoami` fails or prints nothing.|
|2026-Dec-08|1.9.0|`Get-OZOUserInteractive` now returns _False_ in a session started with `-NonInteractive`, including after host parameters that take a value such as `-ExecutionPolicy Bypass`. Fixed `Get-OZOYesNo` looping forever when standard input has ended (it now throws), and `Get-OZO8601Date` following the current culture's calendar and time separator. `Send-OZOMail` checks the server with a short TCP connection instead of `Test-NetConnection`, and gains opt-in `-Port`, `-UseSsl` (STARTTLS; returns _False_ rather than falling back to an unencrypted connection), `-Credential` (only with `-UseSsl`; refuses `[PSCredential]::Empty` and never prompts for a null value) and `-BodyAsHtml`; with `-UseSsl` it warns when the session has set `[System.Net.ServicePointManager]::ServerCertificateValidationCallback`, and then refuses `-Credential` unless `-AllowCustomCertificateValidation` is given; on port 465 its SMTP timeout is 15 seconds. `New-OZOSecurePassword` gains opt-in `-RequireEachClass` and `-AsSecureString`. Added help for `Get-OZOSecureRandomIndex`, output types, `Set-StrictMode`, a Pester test suite, and declared support for Windows PowerShell 5.1 and PowerShell 7 on Windows. Clarified licence notices: GPL-2.0-only (unchanged in substance from earlier versions, which named GPL version 2), and added a copyright line; the module folder now includes the licence.|
|2026-Nov-17|1.8.0|Refactor; fix mail, pipeline, and prompt behavior; improve password generation and documentation with assistance from GitHub Copilot.|
|2026-Sep-19|1.7.0|Added `Get-OZOYesNo`; and minor documentation updates.|
|2025-May-19|1.6.0|Moved _files_ functions to OZOFiles PowerShell Module.|
|2025-Mar-01|1.5.1|Minor bug fix in `Get-OZO8601Date`.|
|2025-Feb-15|1.5.0|Added `Get-OZOUserInteractive`.|
|2025-Feb-15|1.4.0|Added `Get-OZO8601Date`, `Get-OZOChildWriteTime`, `New-OZOSecurePassword`, `Send-OZOMail`, and `Test-OZOLocalAdministrator`.|
|2025-Feb-15|1.3.0|Added `Get-OZOFileToBase64`, `Set-OZOBase64ToFile`, and `Test-OZOPath`.|
|2024-Nov-28|1.2.0|Added `Get-OZO64BitPowerShell`.|
|2024-Nov-12|1.1.0|Added `Get-OZONumberIsOdd`.|
|2024-Nov-08|1.0.0|Initial release; added `Get-OZOHostname`.|
