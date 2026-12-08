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
  help, docs pages, README, SECURITY.md. Lawra's final check pending.
- [~] **M4: Automated test suite**: Pester suite (315 tests, 2026-12-07)
  replaced the smoke script; the live STARTTLS set and Contesta's audit are
  pending.
- [ ] **M5: Release 1.9.0**: after the live TLS test, Lawra and Contesta;
  merge-release, then the human signs and publishes.

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-powershell-module-onboarding-plan-1.md` | Selected | Onboarding plan written by Pshelly, 2026-12-04 |
