# Agent documentation: OZO PowerShell Module

The OZO module (`OZO` on the PowerShell Gallery) is One Zero One's grab-bag of
small, dependency-free helper functions: dates, hostnames, bitness,
interactivity checks, a yes/no prompt, a secure password generator, an SMTP
mail sender and a local-administrator check. Several other OZO modules and
scripts depend on it (OZORegistry, OZOFiles and OZO-Publish-PowerShell
declare it as a requirement).

These files carry project state between sessions. They're written for an
agent, but they're readable by the human. They're maintained by the
`handoff` skill.

## Reading order for a new session

1. [STATUS.md](STATUS.md): where things stand and what to do next. Start here.
2. [PLAN.md](PLAN.md): goals and milestones, done and pending.
3. [KNOWLEDGE.md](KNOWLEDGE.md): facts, commands, pitfalls and expertise.
4. [DECISIONS.md](DECISIONS.md): why things are the way they are.
5. [SOURCES.md](SOURCES.md): research references.
6. [LOG.md](LOG.md): session history, if you need more context.

Approved plans are kept in [plans/](plans/), named
`ozo-powershell-module-<subject>-plan-<variant>.md`.

## Other project docs

- [../README.md](../README.md): installation and the function list.
- [../Documentation/](../Documentation/): one page per function.
- [../CHANGELOG.md](../CHANGELOG.md): release history.
- [../OZO/OZO.psd1](../OZO/OZO.psd1): module manifest (version, exports).
- [../Tests/ozo-tests.ps1](../Tests/ozo-tests.ps1): the existing standalone
  smoke-test script (not Pester).

## Contributors

Agents who have worked on this project, with their role. Each handoff adds
anyone new. Commela builds the credits in the repo's root README from this
list, so keep it accurate and don't remove past contributors.

- Claude (consultant): onboarding setup and coordination
- Pshelly: PowerShell expert; onboarding plan; found the -NonInteractive issue in Get-OZOUserInteractive (2026-12-05)
- Pshelly (2026-12-07): Pester suite, code review, 1.9.0 fixes and opt-in features
- Commela: comments, help, README and documentation pages (2026-12-07)
- PaulBlart: security review of 1.9.0 (2026-12-07)
- Lawra: licensing review (2026-12-07)
- Linny: built the Postfix test relay for the live STARTTLS tests (2026-12-08)
- Pshelly (2026-12-21): fixed B1 and B2 in Invoke-OZOCapturedProcess (job object, input encoding) and the tests from Contesta's audits
- Contesta (2026-12-21): three audits of 1.11.0
- PaulBlart (2026-12-21): security review of Invoke-OZOCapturedProcess and its job object code
- Lawra (2026-12-21): GPL-3.0-only switch
- Contesta: test audit and the live TLS release gate (2026-12-08)
- Pshelly (2026-12-08): fixed the null-credential prompt hang
- 2026-12-15 (1.10.0): Pshelly wrote the 14 new functions, fixes and tests; PaulBlart reviewed both batches; Commela wrote help and pages; Contesta audited
- 2026-12-16 (1.10.0): Pshelly ran the suite elevated on the lab client, the Downloads symlink test included
- 2026-12-17 (1.10.0): Commela updated the README credits

## Project handoff rules

- **Backwards compatibility:** the module is published to the PowerShell
  Gallery and other OZO modules depend on it. Keep every exported function
  (including `Get-OZOSecureRandomIndex`, which is exported although the
  README doesn't list it), parameter name, default, output type and error
  behaviour. Follow the global backwards-compatibility rules: renamed things
  keep an alias, new behaviour goes behind an opt-in parameter.
- **Tests:** before every handoff that changed logic, run the tests in both
  pwsh 7 and Windows PowerShell 5.1 (commands in
  [KNOWLEDGE.md](KNOWLEDGE.md#environment-and-commands)) and record the
  result in STATUS.md.
