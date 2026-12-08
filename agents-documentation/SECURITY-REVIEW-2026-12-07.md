# Security review, OZO 1.9.0, 2026-12-07 (PaulBlart)

**Verdict:** no critical or high findings. The new opt-in mail features
fail closed in every path traced. Publishable once M1 is fixed or
documented and SECURITY.md exists (L1). Read-only review of
`OZO/OZO.psm1` on branch `fix-get-ozouserinteractive-noninteractive`.

## Medium

- **M1** `OZO.psm1:543-547` (CWE-295): `Send-OZOMail -UseSsl` honours a
  process-wide `[Net.ServicePointManager]::ServerCertificateValidationCallback`.
  Many 5.1 admin scripts set it to `{$true}` for self-signed appliances; any
  loaded module can too. An on-path attacker then gets the SMTP AUTH
  exchange (LOGIN = base64 password, often a domain account). Verified PS 7's
  System.Net.Mail.dll references the callback; 5.1 from memory. **Confirmed
  live on both editions 2026-12-08** (Pshelly's dry run against the lab
  relay: with `{ $true }` set, the untrusted port delivered). Revocation
  checking is off by default (low). Fix options: warn when the callback is
  set and `-UseSsl` is used; stronger, refuse with `-Credential` unless an
  explicit opt-in. Don't null the callback (process-wide, races).

## Low

- **L1:** no SECURITY.md (private reporting is on). Commela is adding it.
- **L2:** fail-closed STARTTLS behaviour is proven only against the fake
  SmtpClient. Suggest one opt-in integration test against Postfix on the OZO
  Linux Lab: STARTTLS off (False, no AUTH), untrusted certificate (False),
  trusted (delivered).
- **L3** `:521-522`: `-BodyAsHtml` with untrusted values allows HTML
  injection (links, tracking images). Caller's bug; doc line
  (`[System.Net.WebUtility]::HtmlEncode`).
- **L4:** default path is unencrypted, unauthenticated port 25; correct for
  compatibility; docs must say what it means.

## Confirmed sound

- `:495-498` refusing `-Credential` without `-UseSsl` (runs before any
  connection; message names no user). Keep.
- `:500-503` port 465 warn-and-continue: no credential is sent; SmtpClient
  times out (100 s default). Optional: shorter timeout on 465.
- `:547` NetworkCredential; nothing logged. `UseDefaultCredentials` stays
  false; don't add it without TLS.
- New-OZOSecurePassword: rejection sampling uniform; cap fine. Doc lines:
  plain-text default, don't interpolate into command strings, `:322`
  overclaims AD complexity (only the character-class part), describe
  `-AsSecureString` modestly (single-character fragments remain in managed
  memory; SecureString isn't encrypted on Linux).
- Get-OZOUserInteractive: no trust boundary. Doc line: callers treat False
  as "don't act without explicit consent".
- Test-OZOLocalAdministrator, Test-OZOTcpPort: no findings.
- D2 says abbreviations of at least `-non`; code requires `-noni`
  (correct per Pshelly). Reconcile D2's text.

## Informational

SmtpClient is "not recommended for new development" (no implicit TLS, no
OAuth2; Exchange Online is retiring SMTP AUTH basic auth). Long term:
MailKit or Microsoft Graph. The human's call; not needed for 1.9.0.

## For Lawra

SECURITY.md wording; and whether the EU Cyber Resilience Act applies to
a free, non-commercial GPL module on the Gallery (record once for all
module repos).
