# Session log

Newest first. Use 3–6 lines per session.

## 2026-12-21 (1.11.0 merged and released)

Agents: the consultant.
- PR #16 squash-merged as `8ec8f2a`; release v1.11.0 at that commit:
  https://github.com/onezeroone-dev/OZO-PowerShell-Module/releases/tag/v1.11.0
- `development` rebuilt from `main`. The human published to the Gallery; `-VerifyOnly` Verified
  and the Verified-Upgrade check passed (all 4 files Pass).

## 2026-12-21 (1.11.0: B1 and B2 fixed, ready to release)

Agents: the consultant, Pshelly (fixes and tests), Contesta (two more audits), PaulBlart (new code).
- B2: Windows job object built with Reflection.Emit (D9). B1: `[Console]._inputEncoding` swapped
  on 5.1 under a 10 s `Monitor.TryEnter` (D10). Final run: pwsh 818 passed, 7 skipped; 5.1 822
  passed, 3 skipped; both exit 0; Contesta: Green and sound. OZO-GitHub-Backup: 110/110 both.
- Mutants, second audit (details in [plans/review-1.11.0-round-2.md](plans/review-1.11.0-round-2.md)):
  killed J1, J3, J4, J6, J7, J8, A1-A4, K1-K3, K6, K7, K9, R1, R3, F1, C1-C6, C8, M2, S1,
  E3, E6, N1, O2, O4, O5, O8, T12b, T13, T14, L2, L4, L7; survived then killed by new tests Z1
  (re-stop), M1 (no lock), M4 (wrong lock object); accepted M3, M5, K5, T11 (5.1 only);
  equivalent A5, J2, C7, S2; timing only J5.
- Mutants, third and fourth runs (lock): killed Z1, M1, M4, Enter instead of TryEnter, clock after
  the lock, limits 1000 ms, 0 and -1, no verbose message, Exit without the lock, limit 30000 ms
  (by the L1 test's upper bound), swap when TryEnter fails (by the S1 test; Contesta: not by L1).

## 2026-12-21 (1.11.0: GPL-3.0-only)

Agents: Lawra, Contesta, Commela, PaulBlart (this function only), the consultant.
- Switched from GPL-2.0-only to GPL-3.0-only: both `LICENSE` files, manifest, module header,
  README, CHANGELOG. A new test checks the module's `LICENSE` against the official text's hash.
- Lawra: neither module needs the other, OZOLogger (still GPL-2.0-only) isn't a blocker, and the
  published scripts that require OZO can switch at their own next releases.
- Suite: pwsh 795 passed, 4 skipped; 5.1 796 passed, 3 skipped.
- Contesta: "Green but hollow", two bugs (B1, B2); mutant IDs and results in
  [her report](plans/test-audit-1.11.0.md). No code fixed yet.

## 2026-12-21 (1.11.0: Invoke-OZOCapturedProcess)

Agents: the consultant.
- Added `Invoke-OZOCapturedProcess` for OZO-GitHub-Backup. It reads its streams in chunks, not
  with `ReadToEndAsync`, so a time-out keeps the partial output.
- Suite: pwsh 794 passed, 4 skipped; 5.1 795 passed, 3 skipped; PSScriptAnalyzer clean. Not audited.
- Used for real the same day: OZO-GitHub-Backup backed up 44 repositories through it, in 5.1 and 7.

## 2026-12-19 (README credit: Claude only)

Agents: the consultant, Commela (README edit), Lawra (wording review).
- Acknowledgements in the root README now credits Claude (Anthropic) and Claude Code only,
  not individual agents (the human's decision; wording rules in Orchestrator
  `claude/agents/commela.md`). Contributors below stays the internal record.
- Documentation only; no tests run. Before a release, check the credit's versions
  ("Version N was" versus "and later") still match.

## 2026-12-18 (release v1.10.0, consolidation Phase 4)

- Agents: consultant (merge-release, the human approved the drafts).
- Squash-merged `development` into `main` (PR #15, merge `8d732f4`); release v1.10.0: https://github.com/onezeroone-dev/OZO-PowerShell-Module/releases/tag/v1.10.0.
- `development` rebuilt from `main`. Next: the human publishes to the Gallery with OZO-Publish-PowerShell 2.0.1, then the consultant verifies (`-VerifyOnly` and the Verified-Upgrade check).

## 2026-12-15 (1.10.0 development, function consolidation)

- Agents: consultant, Pshelly, PaulBlart, Commela, Contesta
- Added 14 functions (process, relaunch, signature, download, desktop-user) from OZO scripts in two batches; version 1.10.0 on `development`.
- PaulBlart: batch A 2 low, batch B 4 low, all fixed (batch B L4 is a rule for Phase 2 callers).
- Contesta: Green and sound, 768 (pwsh 7) and 769 (5.1) after she added signature tests; 54 mutants in KNOWLEDGE.md. The Downloads symlink test skips unless elevated: not yet run.

## 2026-12-08 (release v1.9.1)

- Agents: consultant, Contesta
- 1.9.1 prepared: version bump, CHANGELOG, F1 test fix (whoami exit code and Everyone row), Verified-Upgrade pins 1.9.0's unsigned `OZO.psd1` (SHA-256 6E8CCD72...663E = tag blob 9025063a = Gallery copy), `.gitattributes` export-ignore.
- Contesta: Green and sound, 321 passed, 1 skipped, exit 0 in pwsh 7.6.10 and 5.1. New mutants W0 to W8 (whoami oracle broken in 8 ways: missing exe, Git's whoami, empty, list format, no header, exit 1, empty+exit 1, Everyone removed): all killed. Controls C1, C2 (old test without the new asserts) survived, as expected. F1 (returns True) killed, F2 (returns False) survives unelevated (equivalent there), F3 (membership instead of token) killed.
- The human turned on immutable releases in all seven module repos (verified with `gh api`). PR #14 squash-merged as 10ea0d4; released https://github.com/onezeroone-dev/OZO-PowerShell-Module/releases/tag/v1.9.1. Next: the human publishes with OZO-Publish-PowerShell 2.0.0.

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
