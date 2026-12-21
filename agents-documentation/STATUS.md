# Status: resume here

Last handoff: 2026-12-21 (1.11.0: licence switched, audit found two bugs)

**1.11.0 is built on `development`, not released** (2026-12-21). It adds
`Invoke-OZOCapturedProcess`, which OZO-GitHub-Backup 1.0.0 needs, so it must be
released first. **Licence: GPL-3.0-only from 1.11.0** (Lawra, 2026-12-21: no
blocker, and nothing else has to switch first). Suite: pwsh 795 passed, 4
skipped; 5.1 796 passed, 3 skipped; exit 0. PSScriptAnalyzer clean.

**Not ready to release** (Contesta, 2026-12-21: "Green but hollow";
[her report, with tests to paste in](plans/test-audit-1.11.0.md)). Next:
1. **B2, fix it (the human, 2026-12-21), with a Windows job object (Pshelly):** a time-out leaves
   a program running when the process that started it has already ended (`taskkill /T` follows
   parent links). The test to add is described under B2 in her report.
2. **B1, bug, 5.1 only:** with a UTF-8 console, the program's standard input holds a
   byte order mark instead of being empty. Her report has a possible fix; test G10 fails today.
3. H1, H2 and M1 to M8: fix two weak tests, add G1 to G11, and move the misplaced comment at
   `OZO/OZO.psm1:999`.
4. Commela's review is done (2026-12-21); apply her text:
   - CHANGELOG 1.11.0, from "Changed:": "the module's licence is now the GNU General Public
     License, version 3 only (GPL-3.0-only), instead of version 2 only (GPL-2.0-only). Earlier
     versions keep the licence they were released with."
   - `-TimeoutSeconds` (page and help): "Specifies how many seconds the program may run before
     it is stopped, up to 2147483. The default, 0, means no limit."
   - Help `.NOTES`: say, as the page does, that it throws a System.ArgumentException when
     WorkingDirectory isn't a file system folder or an Environment name isn't valid.
   - README: "License" as the heading but "licence" in the text; pick one.
5. Contesta again, then `merge-release`, which the human must approve.

PaulBlart found no security problem in this function as OZO-GitHub-Backup uses it (2026-12-21).

**Released: v1.10.0** (2026-12-18, PR #15, merge `8d732f4`, https://github.com/onezeroone-dev/OZO-PowerShell-Module/releases/tag/v1.10.0),
consolidation Phase 4. **On the PowerShell Gallery, fully signed** (the human
published it with OZO-Publish-PowerShell 2.0.1). Verified 2026-12-18 by the
consultant: the tool's `-VerifyOnly` (Verified) and the independent
Verified-Upgrade check on a fresh `Save-Module` (every `.psd1`/`.psm1` signed
by Sectigo `19427FB7...529D`; every row Pass).
The notes below on v1.9.1 are history.

**OZO 1.9.1 is released and on the PowerShell Gallery with every file
signed** (2026-12-08: PR #14,
https://github.com/onezeroone-dev/OZO-PowerShell-Module/releases/tag/v1.9.1;
published by the human with OZO-Publish-PowerShell 2.0.0). It replaces
1.9.0, whose Gallery `OZO.psd1` was unsigned (the publish tool's v1 signed
the root `PSScriptAnalyzerSettings.psd1` instead). 1.9.1 has no module code
change. Checked independently: the tool's `-VerifyOnly` said "Verified"
(exit 0), and the Verified-Upgrade check passed every file of the Gallery
copy (`OZO.psd1` and `OZO.psm1` signed by Sectigo `19427FB7...529D`).
`Documentation/Verified-Upgrade.md` pins 1.9.0's unsigned manifest
(SHA-256 `6E8CCD72...663E`, equal to tag `v1.9.0` and to the Gallery copy),
so existing 1.9.0 installs still pass; the same page is in all six module
repos and in `~/Git/Orchestrator/claude/knowledge/`.

**Tests:** Contesta's official run for 1.9.1: **Green and sound**, 321
passed, 1 skipped, exit 0 in pwsh 7.6.10 and 5.1.26100.9818;
PSScriptAnalyzer 0 findings; her F1 finding fixed and proved (mutants W1 to
W8 killed; LOG.md and KNOWLEDGE.md). Immutable releases are on (the human,
2026-12-08).

## Blocker

For 1.11.0: the audit findings above.

## Development cycle 1.10.0 (open on `development`, 2026-12-15/16)

Part of the Orchestrator function consolidation (`~/Git/Orchestrator/claude/plans/orchestrator-function-consolidation-plan-1.md`). Fourteen new functions moved here from OZO scripts (list in the CHANGELOG 1.10.0 row). Pshelly wrote them in two batches; PaulBlart reviewed each batch (0 critical/high/medium; all lows fixed; [plans/security-review-consolidation-A.md](plans/security-review-consolidation-A.md), [-B.md](plans/security-review-consolidation-B.md)); Commela wrote the docs; Contesta: Green and sound, 768 passed (pwsh 7.6.11) and 769 (5.1), after adding signature-check tests; Pshelly then gave three skips reasons and added a Downloads symlink test. **Not yet run:** the symlink test skips unless elevated; run the suite elevated (OZO Lab Windows client) before publishing. Caller notes for Phase 2: [plans/consolidation-notes.md](plans/consolidation-notes.md). Waits for the publication party (the human publishes); before it, Contesta re-runs the suite.

## Next steps

1. **OZO-Lab raises its OZO pin** (1.8.0 today) to 1.9.1, as part of OZO
   Lab's pin review (`~/Git/Orchestrator/claude/global-projects/ozo-lab/STATUS.md`).
   That's OZO-Lab's work, not this repo's.
2. **Optional test (Pshelly):** add a `[PSCredential]::Empty` case to the
   no-host runspace test (`Tests/Unit/Send-OZOMail.Tests.ps1:~326-349`).
3. **Optional elevated run:** mutant F2 (`Test-OZOLocalAdministrator`
   always returns False) survives unelevated, because the oracle expects
   False there. One run of the suite from an elevated console would cover
   the True path (Contesta, 2026-12-08). Needs the human (UAC).
4. **Optional (Linny):** a relay-side `mark <token>` verb would let the live
   log check slice per test (Pshelly's note; the time window passed the gate).

## Done but unverified

- On 5.1 headless with stdin at EOF, `-Credential "bob"` (a string) bound an
  empty credential instead of prompting (Commela, with a test function, not
  Send-OZOMail itself); an attached console with nobody at it might hang.
- The Verified-Upgrade procedure's install steps (5 and 6) weren't rerun for
  1.9.1; steps 1 to 3 (the check) were, on the Gallery copy.

## Open questions

- `Send-OZOMail` accepts a whitespace-only user name such as
  `[PSCredential]::new(" ", $ss)` (Contesta). Low risk (the server rejects
  it, nothing goes out unencrypted). The human, 2026-12-08: note for later;
  decide in a later version (`IsNullOrWhiteSpace`?).
- Long term (PaulBlart, informational): SmtpClient is not recommended for
  new development; MailKit or Microsoft Graph some day?
- EU Cyber Resilience Act applicability (Lawra, informational, all module
  repos): a one-time verified record is still to do.
- When may the 1.9.0 pin come out of Verified-Upgrade? Only when machines
  with 1.9.0 no longer matter; the human decides.
