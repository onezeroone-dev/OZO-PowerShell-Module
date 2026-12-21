# Status: resume here

Last handoff: 2026-12-21 (1.11.0 released, on the Gallery and verified)

**1.11.0 is merged and released on GitHub** (PR #16, `8ec8f2a`,
[v1.11.0](https://github.com/onezeroone-dev/OZO-PowerShell-Module/releases/tag/v1.11.0)),
**on the PowerShell Gallery, fully signed** (the human published it with
OZO-Publish-PowerShell). Verified 2026-12-21 by the consultant: the tool's
`-VerifyOnly` (Verified, exit 0) and the independent Verified-Upgrade check
on a fresh `Save-Module` (`OZO.psd1` and `OZO.psm1` signed by Sectigo
`19427FB7...529D`; all 4 rows Pass). It adds `Invoke-OZOCapturedProcess`, which
OZO-GitHub-Backup 1.0.0 needs, and switches the licence to GPL-3.0-only.
B2 (job object, D9) and B1 (empty stdin on 5.1, D10) were fixed before release.

**Reviews, all 2026-12-21:**
- **Contesta, final official run: Green and sound, ready to release.**
  pwsh 7.6.11: 818 passed, 0 failed, 7 skipped, exit 0. 5.1.26100.10248:
  822 passed, 0 failed, 3 skipped, exit 0. PSScriptAnalyzer: 0 findings.
  The tests hold under heavy CPU load. Audits:
  [first](plans/test-audit-1.11.0.md),
  [second and PaulBlart's](plans/review-1.11.0-round-2.md); mutant results
  in `LOG.md`.
- **PaulBlart: ready to release.** 0 critical, high or medium. L1 (lock
  wait without a limit) fixed; L2 accepted (below).
- **Commela's** wording applied (CHANGELOG, `-TimeoutSeconds`, `.NOTES`,
  README: "license", as in every OZO README).
- **OZO-GitHub-Backup's suite** against this working copy: 110 passed, 0
  failed, 0 skipped, in pwsh 7 and 5.1.

**Released before this:** v1.10.0 (2026-12-18), on the Gallery and fully
signed; verified with `-VerifyOnly` and the Verified-Upgrade check.

## Blocker

None.

## Next steps

1. **OZO-GitHub-Backup**
   (`../../OZO-GitHub-Backup/agents-documentation/STATUS.md`): go public
   and release, each after asking the human.
2. **OZO-Lab raises its OZO pin** (1.8.0) in OZO Lab's pin review
   (`~/Git/Orchestrator/claude/global-projects/ozo-lab/STATUS.md`).
3. **Optional:** a `[PSCredential]::Empty` case in the no-host runspace test
   (`Tests/Unit/Send-OZOMail.Tests.ps1:~326-349`, Pshelly); one elevated run
   to cover the True path of `Test-OZOLocalAdministrator` (mutant F2; needs
   the human for UAC); a relay `mark <token>` verb (Linny).

## Done but unverified

- `Invoke-OZOCapturedProcess`, not tested: an elevated child, a child that
  is a scheduled task or service, a real scheduled task as the caller, a
  WDAC or Constrained Language machine, and endpoint products other than
  Defender (Reflection.Emit P/Invoke; PaulBlart's I3, Defender didn't
  object).
- On 5.1 headless with stdin at EOF, `-Credential "bob"` bound an empty
  credential instead of prompting (Commela, with a test function); an
  attached console with nobody at it might hang.
- The Verified-Upgrade install steps (5 and 6) weren't rerun for 1.9.1.

## Accepted limits (1.11.0)

- **PaulBlart L2 (low, unverified, older than 1.11.0):** `taskkill /T` could
  treat an unrelated orphan as a child through a reused PID. If revisited:
  `Process.Kill($true)` on 7.
- A child started in the 1 to 2 ms before job assignment, which then ends,
  can leave its own child running. 0 escapes in 68 tries (Pshelly), 0 in
  30 (Contesta).
- Failing open (no job object) is reported only with `-Verbose`
  (PaulBlart I2). A warning would change output, so it's the human's call
  if it ever matters.

## Open questions

- `Send-OZOMail` accepts a whitespace-only user name (Contesta, low). The
  human, 2026-12-08: decide in a later version.
- Long term (PaulBlart): SmtpClient isn't recommended for new development;
  MailKit or Microsoft Graph some day?
- EU Cyber Resilience Act applicability (Lawra, all module repos): a
  one-time verified record is still to do.
- When may the 1.9.0 pin come out of Verified-Upgrade? The human decides.
