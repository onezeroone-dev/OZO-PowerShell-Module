# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Existing tests (smoke script, not Pester):** from any folder,
  `pwsh -NoProfile -File .\Tests\ozo-tests.ps1` and
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\ozo-tests.ps1`.
  It imports the module from the repo's `OZO\OZO.psd1`, prints
  `[PASS]`/`[FAIL]` lines and exits 1 on any failure. It replaces
  `Read-Host` and `Test-NetConnection` with functions inside the module
  scope, so it never prompts or sends mail. **Verified** (2026-12-04,
  Pshelly): 11 passed, 0 failed, 0 skipped, exit 0, in both pwsh 7 and
  Windows PowerShell 5.1.26100.
- **Static checks:** `Invoke-ScriptAnalyzer -Path . -Recurse -Severity
  Warning,Error` (PSScriptAnalyzer 1.25.0 on the workstation; the repo has
  no settings file). **Verified** (2026-12-04): in `OZO.psm1`, one warning,
  PSUseShouldProcessForStateChangingFunctions on `New-OZOSecurePassword`
  (line 200; a false positive in spirit, since it changes nothing). The other
  9 warnings are in `Tests/ozo-tests.ps1` (Write-Host, plural nouns, the
  `Read-Host` override).
- **Tooling on the workstation:** Pester 6.2.0 and 3.4.0 (the 5.1 inbox
  copy), PSScriptAnalyzer 1.25.0. **Verified** (2026-12-04).

## Architecture and key facts

- One script module, `OZO/OZO.psm1`, with manifest `OZO/OZO.psd1`:
  version 1.8.0, `PowerShellVersion = '5.1'`, no `RequiredModules`, an
  explicit `FunctionsToExport` list of 10 functions matching the
  `Export-ModuleMember` call. **Verified** (read 2026-12-04).
- `Get-OZOSecureRandomIndex` is a helper for `New-OZOSecurePassword` but is
  exported and has its own doc page; the README function list omits it.
  **Verified**.
- Dependents: OZORegistry (uses `Get-OZOUserInteractive`,
  `Test-OZOLocalAdministrator`), OZOFiles (declares OZO 1.6.0 in
  `RequiredModules`), OZO-Publish-PowerShell (`#Requires` OZO 1.4.0, uses
  `Test-OZOLocalAdministrator`). **Verified** by reading those repos.
- The workstation has OZO 1.7.0 installed under
  `C:\Program Files\WindowsPowerShell\Modules`; the repo is at 1.8.0. Tests
  must import the repo copy by path, as `ozo-tests.ps1` does. **Verified**.
- `Send-OZOMail` uses `System.Net.Mail.SmtpClient` on port 25 with no TLS
  or authentication, and `Test-NetConnection` (Windows-only) as a
  pre-check. **Verified** by reading.
- `Test-OZOLocalAdministrator` checks whether the current token is in the
  Administrators role. Under UAC, an administrator in a non-elevated session
  gets False. **Inferred** from the .NET `WindowsPrincipal.IsInRole`
  behaviour; worth confirming and documenting.
- `New-OZOSecurePassword` returns a plain `[String]`. **Verified**.

## Pitfalls and fixes

- None recorded yet.

## Hypotheses to test

- `Get-OZOHostname` with no argument returns `$Env:COMPUTERNAME`, which is
  empty on Linux or macOS pwsh. **Hypothesis**: only matters if the module
  claims cross-platform support (the manifest doesn't declare
  `CompatiblePSEditions`).
