# Session log

Newest first. Use 3–6 lines per session.

## 2026-12-08 (after release: unsigned manifest)

- Agents: consultant
- The human published 1.9.0. The Gallery copy's `OZO.psd1` is unsigned: v1 of the publish tool signed the root settings file instead.
- The plan is 1.9.1 with every file signed, once OZO-Publish-PowerShell 2.0.0 is ready.

## 2026-12-08 (release v1.9.0)

- Agents: consultant, Pshelly, Commela, Contesta
- Empty-credential refusal, whoami full path, Copilot credit (the human's answers); Contesta Green and sound, 321 passed
- Merged PR #13 (68d16ed); released https://github.com/onezeroone-dev/OZO-PowerShell-Module/releases/tag/v1.9.0
- Repo moved to `development`; Gallery publish is the human's next step

## 2026-12-08 (release gates)

- Agents: consultant, Pshelly, Commela, Lawra, Contesta
- Pshelly fixed the null-credential prompt hang (D6) and the width-fragile
  help test; regression test in a hostless runspace fails fast on the old code.
- Commela aligned Send-OZOMail help and docs with D4/D6; Lawra's final check
  passed (wording in D7); credits now include Linny and Contesta.
- Contesta: Green and sound; 319 passed, 1 skipped in both editions; AD lab
  client 5.1 and 7 with no hang; 13 of 13 mutants killed. Ready for merge-release.

## 2026-12-08

- Agents: consultant, Linny, Pshelly, Contesta
- Linny built the Postfix test relay (restricted tester key, filtered log).
  Pshelly's dry run found and fixed an AuthenticationException bug.
- Contesta: live TLS gate Green and sound (9/9 on 5.1 and 7 from the AD
  lab client); the unit suite on the client found a 5.1 null-credential
  prompt hang (blocks release) and a width-fragile help test.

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
