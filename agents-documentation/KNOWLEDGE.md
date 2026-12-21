# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Unit tests (Pester 5.5+), from the repository root, in both editions:**
  `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` and
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1`.
  Exit 0 only when the run passed; otherwise the number of failures (at
  least 1). `-IncludeKnownIssues` also runs the tests tagged `KnownIssue`
  (open findings, expected to fail; each also carries the finding ID). The
  tests import the repo's `OZO\OZO.psd1` (never an installed copy), mock
  everything external and never send mail (fake SmtpClient plus the
  unresolvable `smtp.ozo-test.invalid`). **Verified** (2026-12-08,
  Contesta's official run): 319 passed, 0 failed, 1 skipped, exit 0, on
  pwsh 7.6.10 and 5.1.26100 (1.9.1, 2026-12-08: 321 passed, 1 skipped); on the AD lab client over PowerShell Direct
  307 passed, 13 skipped (12 `Get-OZOUserInteractive` child-session cases
  need a user-interactive parent), exit 0 in both editions, no hang.
  **1.10.0 (2026-12-16, Contesta's official run, uncommitted):** pwsh
  7.6.11: 768 passed, 3 skipped; 5.1.26100.10248: 769 passed, 2 skipped;
  exit 0 in both (the extra skips are the edition-specific Save-OZODownload
  callback tests). `Tests/ozo-tests.ps1` was retired (D3).
- **Help edits need a test run.** `Tests/Unit/Module.Tests.ps1` reads the
  comment-based help (description, example, documentation link, every
  parameter documented, synopsis) and the README function list, so a
  help-only or README change is not documentation-only in this repo.
- **Static checks:** `Invoke-ScriptAnalyzer -Path . -Recurse -Settings
  .\PSScriptAnalyzerSettings.psd1` (Error and Warning). **Verified**
  (2026-12-07): no findings. Also `Test-ModuleManifest .\OZO\OZO.psd1`.
- **Tooling on the workstation:** Pester 6.2.0 and 3.4.0 (the 5.1 inbox
  copy), PSScriptAnalyzer 1.25.0. **Verified** (2026-12-04).
- **Live TLS tests (opt-in, a 1.9.0 release gate, D4 and D5):** never run
  by `Invoke-UnitTests.ps1` (it runs only `Tests\Unit`). Run from the **OZO
  AD Lab Windows 11 client** (D5), from the repository root, in both
  editions:
  `pwsh -NoProfile -File .\Tests\Invoke-LiveTests.ps1 -MailServer 172.16.1.4 -From ozo@ozo-test.lab -To ozotest@ozo-test.lab -SshTarget ozo-relay -MailboxPath /var/mail/ozotest`
  and the same with
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-LiveTests.ps1 ...`.
  It prompts for the relay's SMTP AUTH account `ozosmtp` (never stored in a
  repo); `-PlainPort` 2525, `-UntrustedPort` 2526 and `-TrustedPort` 587
  are the defaults. Without `-SshTarget`, the log and mailbox checks skip
  with a reason, and **the release gate needs them**. `-MailboxPath` is
  kept for compatibility only: the relay's `count` verb reads its fixed
  mailbox. Run without a relay (`Invoke-Pester .\Tests\Integration`), every
  test skips. **Verified** 2026-12-08 (Contesta, from the AD lab client):
  9/9 on 5.1 and 7, exit 0. Contesta judged on 2026-12-08 that the changes
  since (null-credential check, help text) don't touch the live path for a
  real credential, so no rerun was needed.

## Live TLS test relay (for `Tests\Invoke-LiveTests.ps1`)

Built by Linny on the OZO Linux Lab Debian 13 VM, 2026-12-08. **The lab doc
is the source of truth:** `~/Git/Orchestrator/claude/labs/ozo-linux-lab.md`,
"OZO test SMTP relay" (ports, files, CA, logging, tester key, build script,
checks). What this repo's tests rely on:

- **Address:** `-MailServer 172.16.1.4`. `relay.ozo-test.lab` doesn't
  resolve on Windows (the AD lab client resolves through the DC). The 587
  certificate's SAN has `IP:172.16.1.4` and `DNS:relay.ozo-test.lab`.
- **Ports:** 2525 `postfix-plain` (no STARTTLS, AUTH offered in clear as
  bait); 2526 `postfix-untrusted` (STARTTLS, self-signed, AUTH only after
  TLS); 587 `postfix-trusted` (STARTTLS required, lab-CA certificate, AUTH
  only after TLS).
- **SSH: the restricted `ozo-relay-tester` key, never `agents-lab-vms`.**
  An SSH config alias `ozo-relay` points at it; its forced command accepts
  only three verbs, and the tests send only these:
  - `time`: the relay's epoch, the start of each test's log window (so
    clock skew can't hide a line);
  - `log <epoch>`: the smtpd journal since then: full lines for
    `postfix-plain` and `postfix-untrusted`, but only `sasl_method=` and
    `sasl_username=` lines for `postfix-trusted` (the raw 587 debug log
    holds the real password's base64 and never leaves the VM);
  - `count <32 lowercase hex token>`: `grep -c` in `/var/mail/ozotest`
    (always exit 0).
  Anything else exits 1, and the test helper throws on any non-zero exit,
  so a check can't pass on empty output.
- **How "no AUTH sent" is checked:** `debug_peer_list` covers
  172.16.1.0/24, so smtpd logs every client command
  (`postfix-plain/smtpd[pid]: < host[ip]: EHLO ...`). For 2525 the window
  must contain an `EHLO` line and no `< ...: AUTH` line, nor the canary user
  name or its base64; for 2526 a `STARTTLS` line and no canary and no
  `sasl_username=`. The 587 credential test is the positive control: its
  window must contain `sasl_username=ozosmtp`. Don't run
  `/root/ozo-relay-verify.sh` during a test run: its canary AUTH on 2526
  would land in a window.
- **Windows side:** the lab CA root only, in the AD lab client's
  `Cert:\LocalMachine\Root` (D5). Never trust the 2526 certificate; never
  import the CA on the workstation.
- **Linny's departures from the original spec, accepted by the consultant:**
  no relaying at all (`mynetworks = 127.0.0.0/8`, `smtpd_relay_restrictions
  = reject_unauth_destination`; mail to `ozo-test.lab` is accepted
  unauthenticated on all three ports, and `error:` transports are a second
  wall); the CA is name-constrained to `ozo-test.lab` and
  `172.16.1.4/32`, and its private key was shredded after signing; SASL is
  Dovecot with a `passwd-file`, so `ozosmtp` isn't a system account.
- **What each port proves:** 2525 with `-UseSsl` returns False with an
  SmtpException and no AUTH; 2526 returns False (untrusted certificate),
  with no AUTH; 587 delivers, with and without `-Credential`; a session
  callback of `{ $true }` makes 2526 deliver without a credential (proves
  SmtpClient honours the callback in that edition) and makes `-Credential`
  throw before connecting.
## Architecture and key facts
- One script module, `OZO/OZO.psm1`, with manifest `OZO/OZO.psd1`:
  version 1.9.1 on `development` (1.9.0 on the Gallery, with an unsigned manifest), `PowerShellVersion = '5.1'`, no `RequiredModules`, an
  explicit `FunctionsToExport` list of 10 functions matching the
  `Export-ModuleMember` call. **Verified** (read 2026-12-04).
- `Get-OZOSecureRandomIndex` is a helper for `New-OZOSecurePassword` but is
  exported and has its own doc page; the README function list omits it.
  **Verified**.
- Dependents: OZORegistry (uses `Get-OZOUserInteractive`,
  `Test-OZOLocalAdministrator`), OZOFiles (declares OZO 1.6.0 in
  `RequiredModules`), OZO-Publish-PowerShell (`#Requires` OZO 1.4.0, uses
  `Test-OZOLocalAdministrator`). **Verified** by reading those repos.
- The workstation has OZO 1.7.0 installed under
  `C:\Program Files\WindowsPowerShell\Modules`; the repo is at 1.8.0. Tests
  must import the repo copy by path, as `ozo-tests.ps1` does. **Verified**.
- `Send-OZOMail` uses `System.Net.Mail.SmtpClient` on port 25 with no TLS
  or authentication, and `Test-NetConnection` (Windows-only) as a
  pre-check. **Verified** by reading.
- `Test-OZOLocalAdministrator` checks whether the current token is in the
  Administrators role. Under UAC, an administrator in a non-elevated session
  gets False. **Inferred** from the .NET `WindowsPrincipal.IsInRole`
  behaviour; worth confirming and documenting.
- `New-OZOSecurePassword` returns a plain `[String]`. **Verified**.

## Pitfalls and fixes

- **Binding `$null` to `[ValidateNotNull()][PSCredential]` prompts for a
  credential** (in both editions; under PowerShell Direct on 5.1 the prompt
  never returns). Fixed in 1.9.0 (D6): `-Credential` is a plain
  `[PSCredential]` and `$null` is rejected in the body. Shared entry:
  `~/Git/Orchestrator/claude/knowledge/powershell-pitfalls.md`. **Verified**
  2026-12-08.
- **`Out-String` wraps at the host width** (99 columns under PowerShell
  Direct): help tests use `Out-String -Width 4096`. **Verified** 2026-12-08.

- **`Invoke-OZOCapturedProcess` stops a tree in two ways, and needs both.**
  `taskkill /T` runs first, while the parent links are intact; then
  `TerminateJobObject` stops programs whose parent has ended. **Verified**
  2026-12-21 (Pshelly), 7.6.11 and 5.1.26100: removing either one fails a
  test.
  - The program is assigned to the job just after `Process.Start`: about 1 to
    2 ms, 12 to 17 ms on the first call; `cmd.exe` took at least 26 ms to start
    a child. A child started in that gap is outside the job, but `taskkill`
    still finds it while the program runs. What can escape is a program below
    such an early child, once that child has ended. Never seen in 68 tries.
  - The job has no limits on purpose. Kill-on-close would stop a program that
    was meant to keep running, and allowing breakaway would let a program
    escape the time limit.
  - `New-OZOProcessJob` builds its Windows calls in memory with
    `Reflection.Emit`, not `Add-Type`, and returns nothing on any failure; the
    function then relies on `taskkill` alone.
- **In 5.1 its standard input is kept empty by swapping the private field
  `System.Console._inputEncoding`** around `Process.Start`, under a lock on
  `[System.Console]`. Don't change this to `[Console]::InputEncoding`: see
  "byte order mark" in the shared `powershell-pitfalls.md`.
  - The lock waits at most 10 s (`Monitor.TryEnter`, `$LockMilliseconds`),
    then the program starts without the swap and a verbose message says so
    (cost: its input may start with a byte order mark). A runspace holds the
    lock only while it starts a program, so a longer wait means something
    else holds it and may never let go; `Monitor.Enter` hung the call, and
    pipeline stop with it (PaulBlart's L1, 2026-12-21). The time limit's
    clock starts before the lock, so the wait counts against
    `TimeoutSeconds`. Keep the limit well above 3 s: Contesta's test holds
    the lock for about 3 s and expects the call still to be waiting.
    **Verified** 2026-12-21 (Pshelly), 5.1.26100: the old `Monitor.Enter`
    hadn't returned after 60 s; the test "starts the program anyway ...
    never releases the input encoding" kills it and a clock started after
    the lock.

## Contesta's mutants (2026-12-08, at acde747; harness not kept)

All killed by `Send-OZOMail.Tests.ps1` and `Module.Tests.ps1` (pwsh 7; N1,
N3, N4, A1 and D3 also in 5.1): **N1** body null check removed; **N3**
`[ValidateNotNull()]` restored; **N4** `[ValidateNotNullOrEmpty()]`;
**A1** AuthenticationException catch removed; **D1** D4 refusal removed;
**D2** refusal ignores `-AllowCustomCertificateValidation`; **D3** function
clears the session callback; **D4** callback warning made verbose; **D5**
callback check without `-UseSsl`; **D6** whole callback block removed;
**C1** credential-without-`-UseSsl` check removed; **L1** Send-OZOMail
`.LINK` broken; **T1** credential not handed to the client.

## Contesta's mutants for the empty-credential check (2026-12-08, at 984bdd7 + diff)

Harness in the scratchpad (not kept). Run on `Send-OZOMail.Tests.ps1`, pwsh 7
and 5.1, identical results. **O0** pre-fix `OZO.psm1`: killed. **E1** check
removed: killed. **E2** condition inverted: killed. **E3** reference-compare
to `[PSCredential]::Empty`: survived, *equivalent*. **E4** `ContainsKey`
guard dropped: killed. **E5** error ID changed: killed. **E6** check after
the TCP probe: killed. **E7** check after the `-UseSsl` check: killed. **E8**
Write-Error + return $false: killed. **E9** check only with `-UseSsl`:
killed. **E10** `-eq [PSCredential]::Empty`: survived, *equivalent*.
E3/E10 are equivalent because `[PSCredential]::new()` refuses a null or
empty user name, so Empty is the only PSCredential with one (verified in
both editions). Old mutants N1, C1, T1, D1, A1 rerun: all still killed.

## Contesta's mutants for 1.10.0 (2026-12-16, uncommitted `development`; harness not kept)

The 14 new functions. IDs carry a `C-` prefix so they don't clash with the
sections above. Each mutant was a one-place text change in a throwaway copy
outside the repo, run against the function's own test files in child
processes, in pwsh 7.6.11 and 5.1.26100; results identical in both editions
unless stated. **Killed:** quoting C-Q1 `\z` back to `$` (the L1 bug), C-Q2
backslashes before a quote not doubled, C-Q3 trailing backslashes not
doubled, C-Q4 NUL check removed; relaunch arguments C-R1 value passed as a
separate `-Name "v"`, C-R2 name patterns `$` not `\z`, C-R3
`-InheritExecutionPolicy` ignored, C-R4 `Undefined` passed on, C-R5
collection check removed, C-R6 `-non` read as -NonInteractive; relaunch
C-X1 marker check removed, C-X2 marker not removed, C-X3 System32 instead of
Sysnative, C-X4 marker not set, C-X5 policy switch not forwarded; download
C-S1 https checked on the first hop only, C-S2 only short downloads refused,
C-S3 hash not compared, C-S4 partial file not deleted, C-S5 callback refusal
removed (5.1 only; on 7 the tests are skipped by design), C-S6 one redirect
too many, C-S7 auto-redirect on, C-S8 partial file kept when a length was
sent, C-S9 SHA-1 instead of SHA-256; Microsoft signature C-G1 only NotSigned
refused, C-G3 any CN accepted among several, C-G4 any subject O accepted,
C-G5 issuer O not checked, C-G6 trailing data allowed, C-G8 unknown string
type read as ASCII; module signature C-M1 timestamp not required, C-M2 no
signer passes with "none" (I3), C-M3 folder link not checked, C-M4 item link
not checked, C-M5 hidden files skipped, C-M6 `.exe` not checked; Downloads
C-D1 link check removed, C-D3 SID pattern `$`, C-D4 unchecked folder only
verbose; desktop SID C-E1 any `*\explorer.exe` accepted, C-E2 unreadable
owner skipped instead of returning nothing, C-E3 SID format `$`, C-E4
`-WhatIf:$false` dropped; C-P1 -NoExit ignored, C-P2 name matched as a
suffix; C-A1 Resolve-OZOAccountName throws; C-V1 collection enumerated;
C-B1 rename compared case-sensitively; C-I1 relative working folder passed
raw.

**Survived, then killed by tests Contesta added** to
`Tests/Unit/Test-OZOMicrosoftSignature.Tests.ps1` (both editions): **C-G2**
issuer accepted when any of several O values is Microsoft Corporation (two
new cases, an issuer with a second O in either order); **C-G7** an attribute
with a second value inside its SEQUENCE accepted (new malformed-encoding
case, hand-built bytes).

**Survived, equivalent:** **C-R7** script path quoted naively (a Windows
file path can't contain `"` or end in `\`); **C-D5** a dangling junction
treated as missing via `Directory.Exists` (it returns True for a dangling
junction, verified in both editions, so the link check still runs); **C-W1**
`Is64BitOperatingSystem` dropped from Test-OZOWow64Process (identical on
64-bit Windows; only 32-bit Windows tells them apart, not testable here).

## Hypotheses to test

- `Get-OZOHostname` with no argument returns `$Env:COMPUTERNAME`, which is
  empty on Linux or macOS pwsh. **Hypothesis**: only matters if the module
  claims cross-platform support (the manifest doesn't declare
  `CompatiblePSEditions`).
