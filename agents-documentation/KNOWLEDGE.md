# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Unit tests (Pester 5.5+), from the repository root, in both editions:**
  `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` and
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1`.
  Exit 0 only when the run passed; otherwise the number of failures (at
  least 1). `-IncludeKnownIssues` also runs the tests tagged `KnownIssue`
  (open findings, expected to fail; each also carries the finding ID). The
  tests import the repo's `OZO\OZO.psd1` (never an installed copy), mock
  everything external and never send mail (fake SmtpClient plus the
  unresolvable `smtp.ozo-test.invalid`). **Verified** (2026-12-07,
  Pshelly): 295 passed, 0 failed, 1 skipped, 10 not run (C1, C2), exit 0,
  on 7.6.10 and 5.1.26100. `Tests/ozo-tests.ps1` was retired (D3).
- **Help edits need a test run.** `Tests/Unit/Module.Tests.ps1` reads the
  comment-based help (description, example, documentation link, every
  parameter documented, synopsis) and the README function list, so a
  help-only or README change is not documentation-only in this repo.
- **Static checks:** `Invoke-ScriptAnalyzer -Path . -Recurse -Settings
  .\PSScriptAnalyzerSettings.psd1` (Error and Warning). **Verified**
  (2026-12-07): no findings. Also `Test-ModuleManifest .\OZO\OZO.psd1`.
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
