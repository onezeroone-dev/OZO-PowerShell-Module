# Session log

Newest first. Use 3–6 lines per session.

## 2026-12-07

- Agents: consultant, Pshelly, Commela, PaulBlart, Lawra
- The human approved D2 (default change), then D3 (1.9.0 with all review
  fixes and opt-in mail/password features; smoke script retired) and D4
  (certificate-override guard; live STARTTLS test before release).
- Pshelly: Pester suite and review; found the 1.8.1 fix incomplete (M1).
  Commela: docs. PaulBlart: no critical/high. 305 passed on 7 and 5.1.
- Pshelly finished D4 (credential refused under a certificate-validation
  override unless opted in) and wrote the live STARTTLS test set (unrun):
  315 passed on 7 and 5.1.

## 2026-12-05 (fix for -NonInteractive, from the OZO Lab rework)

- Agents: consultant (Pshelly found the issue in the OZO Lab work)
- Branch `fix-get-ozouserinteractive-noninteractive`: `Get-OZOUserInteractive` returns False under `-NonInteractive`; version 1.8.1, CHANGELOG, documentation page and a smoke test that fails on 1.8.0. 12/12 on 7 and 5.1.
- The human published 1.8.0 on 2026-12-05. 1.8.1 waits for the human's decision on D2.

## 2026-12-04

- Agents: consultant, Pshelly
- Onboarding: Pshelly read the module, manifest, docs and smoke tests, ran
  PSScriptAnalyzer (1 module warning) and `Tests/ozo-tests.ps1` (11/11 pass
  in pwsh 7 and 5.1).
- Created `agents-documentation/` and the onboarding plan; added the agent
  documentation pointer to the repo-root `CLAUDE.md`. No code or project
  docs changed.
