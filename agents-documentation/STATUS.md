# Status: resume here

Last handoff: 2026-12-05

The project is in **onboarding**. On 2026-12-04 Pshelly read the module and
wrote the onboarding plan. OZO 1.8.0 was published to the PowerShell Gallery
by the human on 2026-12-05.

A fix for **1.8.1** is on branch `fix-get-ozouserinteractive-noninteractive`.
In 1.8.0, `Get-OZOUserInteractive` returned True in a session started with
`-NonInteractive`, where `Read-Host` and `Get-OZOYesNo` fail. Pshelly found
this while building the OZO Lab rework scripts. 1.8.1 also checks the
host's own parameters for `-NonInteractive` or an abbreviation of it. See
[DECISIONS.md](DECISIONS.md) D2. The version, CHANGELOG and documentation
page are updated.

**Tests:** `pwsh -NoProfile -File .\Tests\ozo-tests.ps1` and
`powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\ozo-tests.ps1`.
Both gave 12 passed, 0 failed, on 2026-12-05. The new test fails on 1.8.0.

## Blocker

The human decides on D2 before merging. The fix changes the function's
default result, and the project handoff rule says new behaviour goes behind
an opt-in parameter.

## Next steps

1. **The human:** read D2. Either merge the branch (squash) and publish
   1.8.1, or ask for the opt-in form instead: keep the old default and add
   a switch such as `-IncludeNonInteractive`. To open the PR, use
   https://github.com/onezeroone-dev/OZO-PowerShell-Module/pull/new/fix-get-ozouserinteractive-noninteractive
2. Then resume onboarding:
   - read the onboarding plan,
     [plans/ozo-powershell-module-onboarding-plan-1.md](plans/ozo-powershell-module-onboarding-plan-1.md),
     and confirm its scope with the human;
   - M2: Pshelly's code review, grouped must fix / should fix / consider;
   - M3 with Commela;
   - M4: a Pester suite.

## Done but unverified

- 1.8.1 isn't published. The OZO Lab scripts don't need it, because they
  check `-NonInteractive` themselves.

## Open questions

- D2: change the default (the branch as it stands) or use an opt-in switch?
- `Get-OZOSecureRandomIndex` is exported and has a Documentation page, but
  the README doesn't list it. Was exporting it intended? It must stay
  exported either way, for backwards compatibility.
- Should `Tests/ozo-tests.ps1` be kept alongside a new Pester suite, or
  replaced by it?
- Known PSSA warning: `PSUseShouldProcessForStateChangingFunctions` on
  `New-OZOSecurePassword` (`OZO/OZO.psm1:225`). It predates 1.8.1.
