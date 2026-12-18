# Security review: consolidation batch B

PaulBlart, 2026-12-15. Read-only review of the seven batch B functions in
`OZO/OZO.psm1` (uncommitted, `development`, module 1.10.0). No code was
changed. Fixes are for Pshelly; each fix needs a test that fails on the
current code.

**Summary:** 0 critical, 0 high, 0 medium, 4 low, 6 informational. The
functions are careful: the SID is validated before it reaches the CIM
filter, every redirect hop is checked for https before it is requested,
failures delete the partial file, the signature checks require Valid status
and a trusted chain, and links fail closed. What remains is hardening and
caller guidance.

## Threat model (short)

- **What is worth protecting:** the elevated (Administrator or SYSTEM)
  context these functions run in, and the integrity of installers, ISOs
  and modules they pick.
- **Who:** code running as the standard desktop user (malware at medium
  integrity, or a less-privileged person signed in while an administrator
  elevates "over the shoulder"); a network attacker between the host and a
  download server; someone who can modify a module folder.
- **Entry points:** the desktop user's profile and Downloads folder, HTTP
  responses (status, Location, body), files presented for signature checks.
- **Context:** on the OZO Lab host the desktop user is usually the human
  and an administrator already, and Microsoft doesn't treat UAC as a
  security boundary, so a desktop-user-to-administrator path here is worth
  hardening but rates low.

## Findings

### L1. Save-OZODownload doesn't check that the whole body arrived (low)

- **Where:** `OZO/OZO.psm1:1436` (`$null = Copy-OZODownloadStream ...`).
- **Weakness:** CWE-354 (improper validation of integrity check value) /
  CWE-345. The byte count is discarded and never compared with
  `Content-Length`.
- **Attack path:** a network attacker (or a flaky proxy) cuts the TCP
  connection mid-transfer. .NET (PowerShell 7) normally throws on a
  premature end of a Content-Length body; whether .NET Framework's
  HttpClientHandler (Windows PowerShell 5.1) always does is from memory and
  unverified. If it doesn't, a truncated file is reported as a complete
  download.
- **Impact:** low. Callers that pass `-ExpectedSha256` (PRE's ISOs) or check
  an Authenticode signature (adksetup.exe) catch it. A caller with neither
  would keep a truncated file.
- **Fix direction:** keep the return value; when `$Length -ge 0` and the
  count differs, throw ("The download from '...' ended after X of Y bytes")
  so the finally block deletes the file. Test: a fake client whose stream
  ends early with a larger Content-Length; it must throw and leave no file.

### L2. Save-OZODownload on Windows PowerShell 5.1 honours a session-wide certificate callback (low)

- **Where:** `OZO/OZO.psm1:1191-1224` (`New-OZODownloadClient`).
- **Weakness:** CWE-295 (improper certificate validation), inherited.
- **Attack path:** on .NET Framework, `HttpClientHandler` goes through
  `HttpWebRequest`, which uses
  `[System.Net.ServicePointManager]::ServerCertificateValidationCallback`
  (from memory; consistent with Microsoft's documentation, not re-read
  today). If any script or module in the same session set it to
  `{ $true }` (a common lab shortcut), every "https" download accepts any
  certificate, and the https-on-every-hop check gives false assurance. A
  network attacker could then serve a different file.
- **Impact:** low for hashed or signature-checked downloads; real for a
  caller that relies on TLS alone.
- **Fix direction:** match batch A's `Send-OZOMail`: when the callback is
  not `$null`, refuse before connecting, with an opt-in
  `-AllowCustomCertificateValidation` switch. Backwards compatible because
  the function is new. Test: set the callback in the test, expect
  `InvalidOperationException` and no request on the fake client; clear it
  in `AfterEach`.

### L3. Test-OZOMicrosoftSignature matches names in the subject and issuer text (low)

- **Where:** `OZO/OZO.psm1:1770-1772`.
- **Weakness:** CWE-347 / CWE-295 (signer identity decided by text
  matching of a formatted distinguished name).
- **Attack path:** `.Subject` and `.Issuer` are display strings. An RDN
  value containing a comma is shown quoted, for example
  `OU="x, O=Microsoft Corporation, y"`, and the regex
  `(^|,\s*)O=Microsoft Corporation(,|$)` matches inside the quotes. An
  attacker would still need a chain trusted on this computer and an issuer
  whose O matches, which public CAs won't issue in practice. Note also that
  Microsoft's own code-signing service (Trusted Signing / Artifact Signing)
  issues certificates to third parties from CAs whose O is Microsoft
  Corporation (from memory, not re-verified today), so the issuer check
  doesn't by itself mean "Microsoft signed this"; the subject check carries
  the weight.
- **Impact:** low; requires a CA mis-issuance or a locally added root
  (which already needs administrator rights).
- **Fix direction:** read the names from the certificate structure, not the
  display string: `$Signer.GetNameInfo([System.Security.Cryptography.X509Certificates.X509NameType]::SimpleName,$false)`
  for CN, and the O attribute from
  `$Signer.SubjectName.Format($true)` lines (or an ASN.1 decode), compared
  for equality. Stronger, optional: build the chain and require its root to
  be one of Microsoft's code-signing roots (by thumbprint). Test: a
  certificate (self-signed, made in the test and trusted only in a test
  scope, or a mocked signature object) whose subject is
  `CN=Microsoft Corporation, OU="a, O=Microsoft Corporation, b", O=Contoso`
  must be refused.

### L4. Downloads folder: check-then-use, and failure-path delete follows links (low)

- **Where:** `Get-OZOUserDownloadsPath` (`OZO/OZO.psm1:717-746`) and
  `Save-OZODownload`'s create and delete (`OZO/OZO.psm1:1428`, `1462`).
- **Weakness:** CWE-367 (TOCTOU), CWE-59 (link following).
- **Attack path:** the desktop user owns their profile, so after
  `Get-OZOUserDownloadsPath` returns, they can rename `Downloads` and put a
  junction in its place (for example to an object-manager symbolic link
  target). An elevated writer then creates, overwrites or, on a failed
  download, deletes a file wherever the link leads. Elevated arbitrary
  file delete is a known route to SYSTEM.
- **Who is exposed today:** CI writes ISOs into the desktop user's
  Downloads (and its help says it refuses a link at or above the folder,
  so it re-checks; not reviewed in depth here). PRE downloads only into its
  own administrators-only temporary folder, which is correct. CVM only
  reads ISOs, and a user's ISO going into their own lab VM is not an
  escalation.
- **Impact:** low; requires code already running as the desktop user, a
  race, and a caller that writes into Downloads.
- **Fix direction (no code change in the module needed beyond docs):**
  both functions already document the limits. Keep the rule in the Phase 2
  plan: **never pass a Downloads path as `Save-OZODownload -OutFile`**;
  download to an administrators-only folder, set the final file's ACL there,
  and only then move it, re-checking the destination folder's attributes
  immediately before the move (as CI's help describes). Optionally, have
  `Save-OZODownload` refuse an OutFile whose existing entry is a reparse
  point (cheap, catches a planted file link). Test for the option: a
  symbolic link or junction at OutFile must be refused and left untouched.

## Informational

- **I1. Get-OZODesktopUserSid:** sound. The SID filter can't be injected
  (`Test-OZOSidFormat` with `\A...\z`, and the CIM filter uses an Int32
  session). An `explorer.exe` whose `ExecutablePath` can't be read is
  skipped silently (`OZO/OZO.psm1:222`); if two accounts ran File Explorer
  and one path were unreadable, the result could be one SID instead of
  "several". Elevated WMI can normally read it, so this is unlikely;
  consider treating an unreadable path as "unknown" (return nothing) to stay
  fail-closed.
- **I2. Get-OZOUserDownloadsPath:** the profile folder itself isn't
  checked for a link (documented). `LocalPath` comes from the
  administrators-only ProfileList, so that's acceptable.
- **I3. Test-OZOModuleSignature:** the extension list is adequate for what
  PowerShell loads implicitly: an unchecked file (for example `.xaml`,
  `.json`, help XML) is loaded only when a signed manifest or script refers
  to it, and the signed referrer is the thing checked. Windows PowerShell
  5.1 can load a `.xaml` workflow module named in a manifest; it can't
  carry an Authenticode signature, so if OZO ever ships one it would always
  be unchecked. Folder links and unreadable subfolders fail closed (the
  function throws). The literal thumbprint "none" for an unsigned file
  would pass only if a caller listed "none" as a thumbprint; harmless, but a
  `$null` sentinel would be cleaner. SHA-1 thumbprints are fine for
  allowlisting here.
- **I4. Test-OZOMicrosoftSignature `-CommonName`:** values are
  regex-escaped, so a caller can't widen the match by accident. Catalog
  signing is handled by `Get-AuthenticodeSignature` (Valid through a
  catalog means the file's hash is in a signed catalog), which is correct.
  No timestamp requirement, which is reasonable for Microsoft binaries.
- **I5. Save-OZODownload:** no maximum size, so a malicious or compromised
  server can fill the disk; a cross-host https redirect is allowed (needed
  for CDNs and fwlinks). Both acceptable; pin `-ExpectedSha256` wherever the
  version is fixed, as PRE does for its ISOs. The OZO Lab release zip in PRE
  wasn't reviewed here.
- **I6. Get-OZOPendingReboot and Resolve-OZOAccountName:** read-only, no
  findings. Translated account names go into log lines; Windows account
  names can't contain line breaks, so no log injection.

## What was read

- In full: the seven functions and the private helpers they call
  (`New-OZODownloadClient`, `Copy-OZODownloadStream`); the "Batch B"
  section of `agents-documentation/plans/consolidation-notes.md`.
- Sampled: OZO-Lab-Implement-Prerequisites (`FindDownloads`,
  `GetTempDirectory`, hash parameters), OZO-Lab-Customize-ISOs and
  OZO-Lab-Create-VMs help text and Downloads handling.
- Not checked: the batch B tests; the callers' Phase 2 changes (not written
  yet); OZO-Windows-Support-Doctor's module path resolution; live behaviour
  of .NET Framework's handler for L1 and L2 (from memory, see each
  finding). No scanners run: PSScriptAnalyzer was already clean per
  Pshelly's notes, and there are no third-party dependencies in these
  functions.

## Status of the findings (Pshelly, 2026-12-15)

Not committed. Suite run with `pwsh -NoProfile -File` (7.6: 723 passed,
0 failed, 3 skipped) and `powershell.exe -File` (5.1: 724 passed, 0 failed,
2 skipped); the skips are the existing service-only test and the L2 tests for
the other edition. PSScriptAnalyzer: 0 findings with the project settings and
with the defaults.

- **L1: fixed.** `Save-OZODownload` keeps the byte count and, when the
  server sent a length, throws "The download from '...' ended after X of Y
  bytes." if they differ; the finally block deletes the file. Tests (fail on
  the old code): a stream that ends early with a larger Content-Length, and a
  longer body than announced; both throw and leave no file. With no length,
  whatever arrives is kept, as before.
- **L2: fixed, and the premise verified.** Checked on this computer with a
  compiled callback that counts its calls, through `HttpClientHandler` with
  `AllowAutoRedirect` off, as `New-OZODownloadClient` builds it. Windows
  PowerShell 5.1 (.NET Framework): the callback is called for every https
  connection; returning True made a self-signed site's download succeed, and
  returning False made www.microsoft.com fail. PowerShell 7 (.NET): never
  called, and the self-signed site was refused either way. So the risk is
  5.1 only. In 5.1 the function now throws `InvalidOperationException`
  before it creates a client when the callback is set, unless
  `-AllowCustomCertificateValidation` (Send-OZOMail's name) is given; with
  it, it warns, as Send-OZOMail does. In 7 there's no check and no warning.
  Tests: refusal with no client created and no file, and the switch (5.1);
  no refusal (7). No script in Orchestrator sets the callback.
- **L3: fixed.** CN and O are read from the certificate's DER-encoded
  subject and issuer (`SubjectName.RawData`, `IssuerName.RawData`) by a
  new private `Get-OZODistinguishedNameValue`, not from display text.
  `GetNameInfo` would cover CN only, and 5.1 has no ASN.1 reader or
  `EnumerateRelativeDistinguishedNames`, so the reader is a small,
  fail-closed one (malformed encoding or an unknown string type throws, and
  the signature is refused). The subject must now have exactly one CN, in
  `-CommonName`, and exactly one O; the issuer exactly one O; both O
  "Microsoft Corporation" (case-insensitive, as before). The Reason text is
  unchanged. Tests use real certificates made in memory (CertificateRequest,
  trusted nowhere, the signature status mocked): the quoted
  `OU="a, O=Microsoft Corporation, b", O=Contoso` subject, the same trick in
  the issuer, a second CN and a second O are refused (all four were accepted
  by the old matching, checked); a multi-valued RDN is accepted; the reader is
  tested for UTF8, T61 and Printable strings and five malformed encodings.
  The optional root pinning was left: it would need Microsoft's root
  thumbprints maintained, and a choice for the human.
- **L4: documented, as asked.** `Get-OZOUserDownloadsPath` and
  `Save-OZODownload` help now say not to download straight into a folder a
  less trusted account can change, such as a user's Downloads, but to an
  administrators-only folder and then move the file. The optional
  reparse-point refusal at OutFile was left for Phase 2.
- **I1: left.** Treating an unreadable `ExecutablePath` as "unknown"
  would change a tested, deliberate behaviour (skipping another account's
  process, which a non-elevated caller can't read). It's a behaviour choice
  for the consultant and the human, not a cheap fix; noted for Phase 2.
- **I2, I4, I5, I6: no change needed.**
- **I3: fixed (cheap part).** `Test-OZOModuleSignature` now never passes a
  file with no signer, even if a caller lists "none" as a thumbprint; the
  Detail text is unchanged. Test added (fails on the old code). The `.xaml`
  note needs no change.
