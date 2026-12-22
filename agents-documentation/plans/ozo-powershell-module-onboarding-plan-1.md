# OZO PowerShell Module: onboarding plan (variant 1)

Status: **Done** 2026-12-08. M1 to M5 finished; later work is in STATUS.md.

Written by Pshelly, 2026-12-04.

The module is published to the PowerShell Gallery and other OZO modules
depend on it, so **backwards compatibility is a hard constraint** for every
step below: no exported function, parameter, default, output type or error
behaviour changes without an alias or an opt-in switch, and anything that
can't be done compatibly goes to the human first.

## A. Read and understand the project (M1)

Done in onboarding on 2026-12-04, recorded in
[../KNOWLEDGE.md](../KNOWLEDGE.md). To refresh it in a later session:

1. Read `README.md`, `CHANGELOG.md`, `OZO/OZO.psd1` and `OZO/OZO.psm1`.
2. Skim `Documentation/` (one page per function) and `Tests/ozo-tests.ps1`.
3. Run the smoke tests in both editions (commands in KNOWLEDGE.md).
4. Note the dependents (OZORegistry, OZOFiles, OZO-Publish-PowerShell): any
   change here can break them.

## B. Initial code review (M2, Pshelly)

**Scope:** `OZO/OZO.psm1`, `OZO/OZO.psd1` and `Tests/ozo-tests.ps1`.

**Checks:**

- PSScriptAnalyzer at Warning and Error, then decide whether the repo needs
  a `PSScriptAnalyzerSettings.psd1` (OZOTaskScheduler has one to copy).
- Compatibility: the manifest says `PowerShellVersion = '5.1'` and has no
  `CompatiblePSEditions`. Decide with the human whether the claim is
  "Windows, 5.1 and 7" and test on exactly that.
- Error handling, `$null` comparisons, pipeline behaviour (`Process`
  blocks), `Set-StrictMode`, and whether functions without
  `[CmdletBinding()]` (`Get-OZO64BitPowerShell`, `Get-OZOUserInteractive`,
  `Get-OZOYesNo`, `Test-OZOLocalAdministrator`) should get it. Adding it is
  compatible except that it makes unknown arguments an error; check
  dependents first (OZO-Publish-PowerShell calls
  `Test-OZOLocalAdministrator -eq $true`, which only works today because the
  function ignores extra arguments).

**Public API to protect:** all 10 exported functions with their current
parameters and output types, including `Get-OZOSecureRandomIndex`.

**Starting points noticed during onboarding** (to confirm in the review, not
yet agreed findings):

- `Send-OZOMail` uses `System.Net.Mail.SmtpClient`, which Microsoft marks as
  not recommended for new development, over unencrypted, unauthenticated
  port 25. Fine for an internal relay, but the docs should say so plainly;
  any TLS or credential support must be opt-in.
- `Send-OZOMail` mixes `return $false` plus `Write-Error` with terminating
  errors for other failures; document exactly which is which (the help
  already tries) and test both paths.
- `Test-OZOLocalAdministrator` reports the current token's elevation, not
  group membership (a non-elevated administrator gets False). Probably the
  intended behaviour for its callers, but the name and docs should say so.
- `New-OZOSecurePassword` returns plain text. Keep that (compatibility);
  consider an opt-in `-AsSecureString`.
- `Get-OZOSecureRandomIndex` is exported though it's a helper. It must stay
  exported; the README list should include it (Commela).

**Output:** a findings list grouped **must fix / should fix / consider**,
each with `path:line`, why it matters, and the proposed fix, sent to the
human before any code changes. Each agreed fix gets a regression test.

## C. Comments and documentation pass (M3, with Commela)

Bring in Commela to:

- Bring comments in `OZO.psm1` in line with the OZOTaskScheduler house style
  (`# Determine if ...` above every `If`, joined one-line comments).
- Replace the `.SYNOPSIS` "See description." placeholders with real
  synopses, check every `.EXAMPLE` runs, and add `.OUTPUTS` where missing.
- Check `Documentation/` pages and the README function list against the
  code (the README omits `Get-OZOSecureRandomIndex`), and add the README
  credits section from the Contributors list.

A documentation-only pass needs a parse check and a link check, not a test
run.

## D. Automated test suite (M4)

The repo has a working smoke-test script (11 checks, both editions pass),
but **no Pester suite**. Under the global testing standard that is a
**CRITICAL** gap for a published module: the script checks happy paths and
two mail failures, but not, for example, `Send-OZOMail` success, Cc/Bcc
handling, invalid addresses, attachment resolution, or the password
generator's distribution and parameter validation in depth.

Proposed suite, modelled on OZOTaskScheduler's `Tests/` layout:

- `Tests/Invoke-UnitTests.ps1`: imports Pester 5.5+ explicitly (5.1 ships
  3.4), runs in pwsh 7 and powershell.exe 5.1, exits with the failure count.
- `Tests/Unit/<Function>.Tests.ps1`, one per exported function, importing
  the module from the repo path. Mock `Test-NetConnection` and wrap
  `SmtpClient` so no mail is ever sent (for example, test through a small
  internal seam, or assert up to the `Send` call); mock `Read-Host` with
  `Mock -ModuleName OZO`.
- `Tests/Unit/Module.Tests.ps1`: manifest exports equal `Export-ModuleMember`
  and the documented list, version present, every exported function has
  comment-based help. This guards the public API.
- Keep or retire `ozo-tests.ps1` as the human decides (see STATUS.md open
  questions).
- Add the test command to the root README and KNOWLEDGE.md.

## Teammates

- **Commela:** section C.
- **Lawra:** before the next Gallery release, check the licence
  statement and attribution: the manifest says GPL 2.0 and links the
  LICENSE file, but the README has no licence section (the sibling modules
  have one) and credits GitHub Copilot in its Acknowledgements.
- **Contesta:** once the Pester suite is meant to be complete, to run and
  audit it independently.
