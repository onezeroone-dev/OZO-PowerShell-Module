# Status: resume here

Last handoff: 2026-12-07

OZO **1.9.0** is nearly ready, on branch
`fix-get-ozouserinteractive-noninteractive` (it moves to `development` at
merge-release). It replaces the never-released 1.8.1 (D3). On 2026-12-07:
Pshelly built a Pester suite and reviewed the code
([REVIEW-2026-12-07.md](REVIEW-2026-12-07.md)); the human approved the fix
list and opt-in features (D2 corrected, D3): the `-NonInteractive` fix now
skips host-parameter values, `Get-OZOYesNo` stops at end of input, dates are
culture-proof, `Send-OZOMail` gains `-Port`, `-UseSsl` (STARTTLS),
`-Credential` (requires `-UseSsl`) and `-BodyAsHtml`, and
`New-OZOSecurePassword` gains `-RequireEachClass` and `-AsSecureString`.
The smoke script is retired. Commela rewrote help, README, docs pages and
SECURITY.md; PaulBlart's security review found no critical or high issues
([SECURITY-REVIEW-2026-12-07.md](SECURITY-REVIEW-2026-12-07.md)). Last full
run: **305 passed, 1 skipped** (the `UserInteractive=false` path) in pwsh
7.6.10 and 5.1.26100 (Commela's run after her docs pass).

**D4 done (Pshelly, 2026-12-07):** with `-UseSsl` and a session-wide
`ServerCertificateValidationCallback`, `Send-OZOMail -Credential` throws
before connecting unless `-AllowCustomCertificateValidation` is given;
otherwise it warns and sends; the callback is never changed. Port 465 gets
a 15-second timeout. **315 passed, 1 skipped**, exit 0, in pwsh 7.6.10 and
5.1 (Pshelly's run); the new tests fail on the previous code (exit 7).
PSScriptAnalyzer 0 findings. An opt-in live test set
(`Tests/Invoke-LiveTests.ps1`, `Tests/Integration/Send-OZOMail.Live.Tests.ps1`)
is written but not run; the relay spec is in
[KNOWLEDGE.md](KNOWLEDGE.md), "Live TLS test relay".

**Relay built and dry run (2026-12-08):** Linny built the Postfix relay on
the Debian lab VM (172.16.1.4) with a restricted tester key (verbs `time`,
`log`, `count`; the real password never reaches the tester). Pshelly's dry
run from the workstation (no certificate imported) **found a real bug**:
an untrusted certificate made `Send-OZOMail` throw
`AuthenticationException` instead of returning False; fixed
(`OZO.psm1:669`) with a unit test that fails on the old code. **316
passed, 1 skipped** in both editions. The dry run also verified that
SmtpClient honours a session certificate callback in 5.1 as well as 7
(PaulBlart's M1 premise), and that no AUTH or canary credential reaches
the bait ports (2525, 2526) in either edition.

## Blocker

The live STARTTLS test (a release gate, D4) needs the OZO Linux Lab, which
the human is rebuilding (2026-12-07).

## Next steps

1. **Pshelly: fix a Windows PowerShell 5.1 hang (blocks release).** The
   live TLS gate PASSED on 2026-12-08 (Contesta, from the AD lab client: 9/9
   on 5.1 and 7, exit 0). But on 5.1, binding `$null` to
   `[ValidateNotNull()][PSCredential]` opens a credential prompt that never
   returns, even under `-NonInteractive`: `Send-OZOMail -Credential $null`
   (`OZO.psm1:577`) hangs, and so does the unit test "rejects a null
   credential" (`Tests/Unit/Send-OZOMail.Tests.ps1:292-294`) headless. One
   fix: drop `[ValidateNotNull()]` and reject `$null` in the body, keeping
   the error type; add a test that fails on the old code under 5.1. Also:
   `Tests/Unit/Module.Tests.ps1:174` `Out-String` needs `-Width` (6 help
   tests fail in a narrow host); optional: a per-test marker for the live
   log window (`Send-OZOMail.Live.Tests.ps1:56`). Then rerun the unit
   suite on the AD lab client under 5.1 (Contesta).
2. **Commela** checks the new `-AllowCustomCertificateValidation` section
   and Notes in `Documentation/Send-OZOMail.md` (help edits need a test
   run). **Lawra's final check** of the notices and credits; Commela's open
   questions for her: is the Copilot credit for 1.8.0 accurate, does "VS
   Code" need a trademark line, does "Active Directory complexity rule" on
   a docs page need a notice, and SECURITY.md's no-warranty line.
3. **Contesta's official run and audit** of the unit suite (including the
   D4 tests), then **merge-release** (ask the human): v1.9.0. The human
   signs and publishes; then OZO-Lab raises its OZO 1.8.0 pin.
4. **OZO-Publish-PowerShell** calls `Test-OZOLocalAdministrator -eq $true`
   (noted in its KNOWLEDGE.md); fix there so OZO could add
   `[CmdletBinding()]` one day.

## Done but unverified

- The real SmtpClient's fail-closed behaviour with STARTTLS (step 2).
- `Publish-Module` packing `OZO/LICENSE` (`Compress-PSResource` verified it).

## Open questions

- Long term (PaulBlart, informational): SmtpClient is not recommended for
  new development; MailKit or Microsoft Graph some day? Not needed for 1.9.0.
