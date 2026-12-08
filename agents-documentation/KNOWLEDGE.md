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
  unresolvable `smtp.ozo-test.invalid`). **Verified** (2026-12-07,
  Pshelly): 295 passed, 0 failed, 1 skipped, 10 not run (C1, C2), exit 0,
  on 7.6.10 and 5.1.26100. `Tests/ozo-tests.ps1` was retired (D3).
- **Help edits need a test run.** `Tests/Unit/Module.Tests.ps1` reads the
  comment-based help (description, example, documentation link, every
  parameter documented, synopsis) and the README function list, so a
  help-only or README change is not documentation-only in this repo.
- **Static checks:** `Invoke-ScriptAnalyzer -Path . -Recurse -Settings
  .\PSScriptAnalyzerSettings.psd1` (Error and Warning). **Verified**
  (2026-12-07): no findings. Also `Test-ModuleManifest .\OZO\OZO.psd1`.
- **Tooling on the workstation:** Pester 6.2.0 and 3.4.0 (the 5.1 inbox
  copy), PSScriptAnalyzer 1.25.0. **Verified** (2026-12-04).
- **Live TLS tests (opt-in, a 1.9.0 release gate, D4):** never run by
  `Invoke-UnitTests.ps1` (it runs only `Tests\Unit`). From the repository
  root, in both editions, against the relay below:
  `pwsh -NoProfile -File .\Tests\Invoke-LiveTests.ps1 -MailServer <relay name in its certificate> -From ozo@ozo-test.lab -To ozotest@ozo-test.lab -SshTarget root@<relay VM> -MailboxPath <mailbox file>`
  and the same with
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-LiveTests.ps1 ...`.
  It prompts for the relay's SMTP AUTH test account (never stored in the
  repo); `-PlainPort` 2525, `-UntrustedPort` 2526 and `-TrustedPort` 587 are
  the defaults. Without `-SshTarget`/`-MailboxPath`, the log and mailbox
  checks skip with a reason, and **the release gate needs them, so pass
  both**. Run without a relay (`Invoke-Pester .\Tests\Integration`), every
  test skips. **Not yet run** (written 2026-12-07; waiting for the relay).

## Live TLS test relay (for `Tests\Invoke-LiveTests.ps1`)

What Linny builds on an OZO Linux Lab VM (AlmaLinux 10 or Debian 13).
Written by Pshelly 2026-12-07; **not built or verified yet**.

- **One Postfix, three smtpd services in `master.cf`**, each with its own
  `syslog_name` so the log says which one answered:
  - **2525, no STARTTLS, AUTH offered in clear (bait):**
    `-o syslog_name=postfix-plain -o smtpd_tls_security_level=none
    -o smtpd_sasl_auth_enable=yes -o smtpd_tls_auth_only=no`.
    If Send-OZOMail ever skipped STARTTLS, it would see AUTH and send the
    credential, and the log would show it.
  - **2526, STARTTLS with a self-signed certificate** (not trusted by the
    Windows test machine): `-o syslog_name=postfix-untrusted
    -o smtpd_tls_security_level=may -o smtpd_tls_cert_file=<self-signed>
    -o smtpd_tls_key_file=<key> -o smtpd_sasl_auth_enable=yes
    -o smtpd_tls_auth_only=yes`.
  - **587, STARTTLS required, certificate from a lab CA** whose root the
    Windows test machine trusts: `-o syslog_name=postfix-trusted
    -o smtpd_tls_security_level=encrypt -o smtpd_sasl_auth_enable=yes
    -o smtpd_tls_auth_only=yes`. The certificate's SAN must contain the
    exact name passed as `-MailServer` (a DNS name, or the VM's IP as an IP
    SAN if Windows can't resolve it).
- **SASL:** Dovecot SASL (`smtpd_sasl_type = dovecot`) offering
  `auth_mechanisms = plain login`. `System.Net.Mail.SmtpClient` uses
  **LOGIN** (also NTLM and Negotiate, which the relay should not offer);
  it doesn't do PLAIN (**inferred** from the .NET source; the live test
  will show it). One test account (for example `ozosmtp`) whose password
  is given to the tester out of band, never in a repo.
- **Delivery stays inside the relay:** `mydestination` includes the test
  domain `ozo-test.lab`; a local user `ozotest` receives into an mbox
  (`/var/spool/mail/ozotest` on AlmaLinux, `/var/mail/ozotest` on Debian);
  `relayhost` empty and `default_transport = error:no outbound mail from
  the OZO test relay`, so nothing can leave. `mynetworks` includes the OZO
  Lab NAT subnet so unauthenticated mail to `ozo-test.lab` is accepted on
  all three ports; `smtpd_recipient_restrictions = permit_mynetworks,
  permit_sasl_authenticated, reject_unauth_destination`.
- **Logging every SMTP command from the test machine (how "no AUTH sent" is
  checked):** `debug_peer_list = <Windows test machine's IP>` and
  `debug_peer_level = 2`. smtpd then logs each client command as
  `postfix-plain/smtpd[pid]: < host[ip]: EHLO ...`, `< ...: STARTTLS`,
  `< ...: AUTH LOGIN`. The test reads `journalctl --no-pager -q --since
  @<relay time>` over SSH (start time from the relay's own `date +%s`, so
  clock skew can't hide a line) and requires, for its window: an `EHLO`
  line (proves the window caught the connection), **no `< ...: AUTH`
  line**, no canary user name or its base64, and no `sasl_username=`. The
  trusted-port test is the positive control: its window must contain
  `sasl_username=<test account>`. By hand:
  `journalctl --since "-5min" | grep -E 'postfix-(plain|untrusted)/smtpd.*(< .*: AUTH|sasl_username)'`
  must print nothing after a run.
- **Access:** SSH from the Windows test machine as root with the agents'
  key (`agents-lab-vms_ed25519`); `journalctl` and the mailbox readable;
  firewall open for 2525, 2526 and 587 from the OZO Lab NAT subnet.
- **Windows side:** import the lab CA's root certificate (only that root)
  into the test user's `Cert:\CurrentUser\Root` (Windows shows a
  confirmation dialog) or `Cert:\LocalMachine\Root` (elevated). Don't
  trust the 2526 self-signed certificate. Remove the CA again when the
  tests are done, if the human prefers.
- **What each port proves:** 2525 + `-UseSsl` returns False with an
  SmtpException and no AUTH; 2526 returns False (untrusted certificate),
  with no AUTH; 587 delivers, with and without `-Credential`; a session
  callback of `{ $true }` makes 2526 deliver without a credential (proves
  SmtpClient honours the callback in that edition, which PaulBlart
  verified only for 7) and makes `-Credential` throw before connecting.

## Architecture and key facts
- One script module, `OZO/OZO.psm1`, with manifest `OZO/OZO.psd1`:
  version 1.8.0, `PowerShellVersion = '5.1'`, no `RequiredModules`, an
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

- None recorded yet.

## Hypotheses to test

- `Get-OZOHostname` with no argument returns `$Env:COMPUTERNAME`, which is
  empty on Linux or macOS pwsh. **Hypothesis**: only matters if the module
  claims cross-platform support (the manifest doesn't declare
  `CompatiblePSEditions`).
