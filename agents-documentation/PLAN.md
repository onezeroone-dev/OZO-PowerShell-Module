# Plan

## Goal

The OZO module is well understood by the agents, reviewed, consistently
commented and documented in the house style, and covered by an automated
Pester suite that runs in pwsh 7 and Windows PowerShell 5.1 on a normal
workstation, all without breaking any existing caller.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [x] **M1: Understand the project**: agents know what each function does,
  who depends on the module, and how it's tested. Onboarding docs written
  2026-12-04; dependents mapped 2026-12-07. Plan:
  [plans/ozo-powershell-module-onboarding-plan-1.md](plans/ozo-powershell-module-onboarding-plan-1.md)
- [x] **M2: Initial code review** (2026-12-07):
  [REVIEW-2026-12-07.md](REVIEW-2026-12-07.md), agreed with the human (D3)
  and fixed; PaulBlart's security review
  ([SECURITY-REVIEW-2026-12-07.md](SECURITY-REVIEW-2026-12-07.md)); D4 done
  2026-12-07.
- [x] **M3: Comments and documentation pass with Commela** (2026-12-07):
  help, docs pages, README, SECURITY.md. Lawra's final check passed
  2026-12-08 (no blockers; her wording applied).
- [x] **M4: Automated test suite** (2026-12-08): Pester suite (319 tests)
  replaced the smoke script; live STARTTLS gate 9/9; Contesta's official
  run and audit Green and sound (13 of 13 mutants killed).
- [x] **M5: Release 1.9.0** (2026-12-08): released, and replaced by 1.9.1
  the same day (signed manifest). 1.10.0 followed on 2026-12-18.
- [ ] **M6: Release 1.11.0** (`Invoke-OZOCapturedProcess`, GPL-3.0-only):
  every review passed 2026-12-21 ([first audit](plans/test-audit-1.11.0.md),
  [second round](plans/review-1.11.0-round-2.md)); waits for the human's
  go-ahead for merge-release, then the human signs and publishes.

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-powershell-module-onboarding-plan-1.md` | Done 2026-12-08 | Onboarding plan written by Pshelly, 2026-12-04 |
| `plans/test-audit-1.11.0.md` | Done | Contesta's first 1.11.0 audit (report, not a plan) |
| `plans/review-1.11.0-round-2.md` | Done | Second 1.11.0 audit and PaulBlart's review (report, not a plan) |
