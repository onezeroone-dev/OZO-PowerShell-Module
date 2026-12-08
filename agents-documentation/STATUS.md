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

**Later on 2026-12-08 (the human approved):** `Send-OZOMail` now refuses
`-Credential ([PSCredential]::Empty)` like `$null` (Pshelly; before, pwsh 7
sent unauthenticated and 5.1 threw a NullReferenceException after the TCP
probe). The `Test-OZOLocalAdministrator` test now calls
`$env:SystemRoot\System32\whoami.exe` (from Git Bash, Git's whoami ran and
the test passed hollowly). The README Copilot credit uses Lawra's wording,
confirmed by the human (Copilot in VS Code; it did code reviews). Commela
reviewed the wording. Contesta reran: **Green and sound**, 321 passed,
1 skipped, exit 0 in pwsh 7.6.10 and 5.1.26100.9818; 11 new mutants (9
killed, 2 equivalent; KNOWLEDGE.md). No AD-lab or live TLS rerun needed (the
check returns before any connection). CHANGELOG date set to 2026-Dec-08.

## Blocker

None. merge-release waits for the human's go-ahead.

## Next steps

1. **Ask the human:** "OK to run merge-release for OZO v1.9.0?" and the
   Copilot question below. If yes, run the `merge-release` skill; set the
   CHANGELOG 1.9.0 date (`CHANGELOG.md:5`, now 2026-Dec-07) to the release
   date first. The human signs and publishes; then OZO-Lab raises its
   OZO 1.8.0 pin.
2. **Test follow-ups (Pshelly, for 1.9.1 or later; not blocking):**
   F1 (Contesta): `Tests/Unit/Test-OZOLocalAdministrator.Tests.ps1:16-23`
   can't tell "whoami failed or printed nothing" from "not in
   Administrators", so it still passes silently when unelevated; capture the
   CSV, assert `$LASTEXITCODE` is 0 and at least one row (Everyone, S-1-1-0)
   before filtering. Optional: add a `[PSCredential]::Empty` case to the
   no-host runspace test (`Send-OZOMail.Tests.ps1:~326-349`).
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

- `Send-OZOMail` accepts a whitespace-only user name such as
  `[PSCredential]::new(" ", $ss)` (Contesta). Low risk (the server rejects
  it, nothing goes out unencrypted). The human, 2026-12-08: note for later;
  decide in a later version (`IsNullOrWhiteSpace`?).
- Long term (PaulBlart, informational): SmtpClient is not recommended for
  new development; MailKit or Microsoft Graph some day?
- EU Cyber Resilience Act applicability (Lawra, informational, all module
  repos): a one-time verified record is still to do.
