# Status: resume here

Last handoff: 2026-12-08

OZO **1.9.0** is ready for release, on branch
`fix-get-ozouserinteractive-noninteractive` (it moves to `development` at
merge-release). It replaces the never-released 1.8.1 (D3). Every gate has
passed: the live STARTTLS gate (9/9 on 5.1 and 7 from the AD lab client,
D4/D5), PaulBlart's security review (no critical or high), Commela's docs,
Lawra's final check (no blockers; D7) and Contesta's official run and audit
(**Green and sound**: 319 passed, 1 skipped, exit 0 in pwsh 7.6.10 and
5.1.26100; on the AD lab client over PowerShell Direct, no hang; 13 of 13
mutants killed, listed in [KNOWLEDGE.md](KNOWLEDGE.md)). The 5.1
null-credential prompt hang that blocked the release is fixed (D6).

**After this handoff (2026-12-08):** Commela added
`Documentation/Verified-Upgrade.md` and replaced the CHANGELOG's unsafe
upgrade steps with a pointer to it (PaulBlart's finding M2; procedure by
Pshelly, reviewed by PaulBlart). Docs only; the unit suite still passes in
both editions (Commela's run), so Contesta's verdict above stands.

## Blocker

None. merge-release waits for the human's go-ahead.

## Next steps

1. **Ask the human:** "OK to run merge-release for OZO v1.9.0?" and the
   Copilot question below. If yes, run the `merge-release` skill; set the
   CHANGELOG 1.9.0 date (`CHANGELOG.md:5`, now 2026-Dec-07) to the release
   date first. The human signs and publishes; then OZO-Lab raises its
   OZO 1.8.0 pin.
2. **Optional test tidy-ups (Pshelly)**, not blocking:
   `Tests/Unit/Send-OZOMail.Tests.ps1:259` comment still says an untrusted
   certificate surfaces as SmtpException (it's AuthenticationException now);
   `:314-339` the regression runspace is unmocked, so a regression would do a
   DNS lookup of `smtp.ozo-test.invalid` (say so in a comment).
3. **Optional (Linny):** a relay-side `mark <token>` verb would let the live
   log check slice per test (Pshelly's note; the time window passed the gate).
4. **OZO-Publish-PowerShell** calls `Test-OZOLocalAdministrator -eq $true`
   (noted in its KNOWLEDGE.md); fix there so OZO could add
   `[CmdletBinding()]` one day.

## Done but unverified

- `Publish-Module` packing `OZO/LICENSE` (`Compress-PSResource` verified it).
- On 5.1 headless with stdin at EOF, `-Credential "bob"` (a string) bound an
  empty credential instead of prompting (Commela, with a test function, not
  Send-OZOMail itself); an attached console with nobody at it might hang.

## Open questions

- **Copilot credit (Lawra):** did GitHub Copilot do *code reviews* for 1.8.0,
  and was it the "Copilot SDK" or Copilot in Visual Studio Code?
  (`README.md:94`, `CHANGELOG.md:6`; her proposed wording:
  "The maintainer wrote versions 1.0.0 to 1.7.0, and
  version 1.8.0 with help from GitHub Copilot in Visual Studio Code, which
  collaborated on code reviews, bug fixes, secure password generation and
  documentation improvements." Drop "code reviews" if not.)
- `Send-OZOMail -UseSsl -Credential ([PSCredential]::Empty)` still binds and
  probably sends unauthenticated (Pshelly, inferred): reject it like `$null`?
  `-Credential` is new in 1.9.0, so now is the cheapest time.
- Long term (PaulBlart, informational): SmtpClient is not recommended for
  new development; MailKit or Microsoft Graph some day?
- EU Cyber Resilience Act applicability (Lawra, informational, all module
  repos): a one-time verified record is still to do.
