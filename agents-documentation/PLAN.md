# Plan

## Goal

The OZO module is well understood by the agents, reviewed, consistently
commented and documented in the house style, and covered by an automated
Pester suite that runs in pwsh 7 and Windows PowerShell 5.1 on a normal
workstation, all without breaking any existing caller.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [~] **M1: Understand the project**: agents know what each function does,
  who depends on the module, and how it's tested. Onboarding docs written
  2026-12-04. Plan:
  [plans/ozo-powershell-module-onboarding-plan-1.md](plans/ozo-powershell-module-onboarding-plan-1.md)
- [ ] **M2: Initial code review**: Pshelly's findings, grouped must fix /
  should fix / consider, agreed with the human (plan section B).
- [ ] **M3: Comments and documentation pass with Commela**: comment-based
  help and comments in the OZO house style, docs pages and README in step
  with the code (plan section C).
- [ ] **M4: Automated test suite**: a Pester suite replacing or extending the
  smoke-test script, mocking SMTP, network and prompts (plan section D).

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-powershell-module-onboarding-plan-1.md` | Selected | Onboarding plan written by Pshelly, 2026-12-04 |
