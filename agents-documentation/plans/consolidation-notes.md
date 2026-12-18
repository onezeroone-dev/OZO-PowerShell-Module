# Function consolidation notes (OZO 1.10.0)

Phase 1 of the Orchestrator function consolidation
(`~/Git/Orchestrator/claude/plans/orchestrator-function-consolidation-survey.md`).
Batch A, written by Pshelly on 2026-12-15. Batch B adds its own sections below.

Source abbreviations: **BL** OZO-AD-Windows-Enable-BitLocker, **EL**
OZO-Windows-Event-Log-Provider-Setup, **WSD** OZO-Windows-Support-Doctor.
None of the source scripts was changed.

Tests: one file per function in `Tests/Unit/`, plus export, parameter and
help checks in `Module.Tests.ps1`. Helpers for real child processes are in
`Tests/Support/OZOChildProcess.ps1`. The documentation pages and README rows
for these seven functions are Commela's; she has written them, and
`Module.Tests.ps1` checks every exported function for both.

## Batch A

### Test-OZOWow64Process

- **Source:** BL, EL and WSD (identical).
- **Differences for Phase 2:** none. Same logic, same output.
- **Note:** it isn't the opposite of `Get-OZO64BitPowerShell`; on 32-bit
  Windows both return False.

### ConvertTo-OZOQuotedArgument

- **Source:** BL (the only copy).
- **Differences for Phase 2:** the same output. New: it accepts pipeline
  input and refuses a NUL character (`ValidatePattern`).
- **Security (PaulBlart):** follows the CommandLineToArgvW and .NET rules.
  Tested by a round trip through a real child's argv on 5.1 and 7, with
  quotes, trailing backslashes, empty strings, a UNC path, `$`, `&|<>^%` and
  a non-ASCII character, plus a control showing that naive quoting merges
  arguments. It doesn't protect against cmd.exe (help says never pass the
  result to `cmd /c`). Quoting keeps an argument whole but doesn't stop
  `powershell.exe -File` reading a dash-leading argument as a parameter name
  (see Get-OZORelaunchArgument).

### Invoke-OZOProcess

- **Source:** BL, EL and WSD (identical).
- **Differences for Phase 2:**
  - `-Arguments` is now optional (default empty); it was mandatory and
    non-empty. Existing calls bind the same way, by name or by position
    (FilePath 0, Arguments 1).
  - New `-WorkingDirectory` (position 2). A relative path is resolved from
    the PowerShell location, not the process's working folder. A missing
    folder, a file or a non-file-system path throws before anything starts.
  - BL's and WSD's test suites replace `Invoke-OZOProcess` with their own
    function in `Tests/Support/OZOTestSupport.ps1`. Once the script uses the
    module's copy, those fakes must become `Mock -ModuleName OZO` or keep
    shadowing it by being defined after the module is imported; check which
    one the script actually calls.
- **Security (PaulBlart):**
  - `UseShellExecute = $false`, no shell. The child inherits the whole
    environment, PSModulePath included (pitfall: a 5.1 child started from 7
    sees 7's module folders).
  - No `-WhatIf`, on purpose: `powershell.exe -File x.ps1 -WhatIf` sets a
    global `$WhatIfPreference` that reaches module functions, so a
    `SupportsShouldProcess` here would silently stop WSD's 64-bit relaunch
    (which carries `-WhatIf` to the child) as well as `sfc` and `gpupdate`.
    Callers wrap their own `ShouldProcess`, as WSD does today.
  - FilePath should be a full path built from `GetFolderPath`; a bare name
    is searched for in folders including the current one (binary planting).
    The function doesn't enforce this; all current callers pass full paths.

### Get-OZORelaunchArgument

- **Source:** BL (quotes the path and passes string values); EL and WSD
  are the same apart from their switch lists and their unescaped path quoting.
- **Parameters:** `-ScriptPath`, `-BoundParameters`, `-HostArgument`
  (positions 0-2, as before), then `-SwitchName` and `-ValueName`.
- **Differences for Phase 2:**
  - **WhatIf, Confirm, Verbose and Debug are always passed on when set**;
    callers list only their own switches. Order: values, then `SwitchName`
    in order, then the four common switches, which reproduces all three
    sources' command lines exactly (tested against WSD's).
  - **String values use `-Name:"value"`, not BL's `-Name "value"`.** Verified
    on 5.1 and 7: `-File x.ps1 -GPOName "-Restart"` fails with "Missing an
    argument" because `-File` reads a dash-leading argument as a parameter
    name (en dash too); the attached form binds it as a value. But the
    attached form drops an empty value (`-GPOName:""` leaves the default),
    so an empty or `$null` value is passed as `-Name ""`, as BL did. BL's
    command line therefore changes text for non-empty values; the child binds
    the same values. If BL's tests assert the exact text, update them.
  - A value that is a collection throws `ArgumentException` (BL would have
    joined it with spaces). A value of another type is passed as `[String]`.
  - Names are matched without regard to case (`$PSBoundParameters` converted
    to `[Hashtable]` may be case-sensitive; the function copies it into a
    literal hashtable). Each switch is passed once.
  - **-NonInteractive** is now found with the module's private
    `Test-OZOHostNonInteractive`, not the regex. Stricter: it stops at
    `-File`, `-Command` or a script path, so `-NonInteractive` meant for the
    script isn't passed to the child's host; it also understands `--noni` and
    value parameters such as `-ExecutionPolicy Bypass`. A first `HostArgument`
    item that doesn't start with `-` or `/` is skipped as the executable
    path, so callers can pass `GetCommandLineArgs()` whole (the default) or
    without the executable.
  - `-Confirm:$false` is still not passed on (as in all sources), so the
    child uses its own default confirmation.
- **Security (PaulBlart):** switch and value names must match
  `^[A-Za-z_][A-Za-z0-9_]*$`, so a name can't inject arguments. Values are
  quoted and attached; round-trip tests in a real child on 5.1 and 7 cover a
  value that tries to close the quote and add `-Restart -Other`, a
  dash-leading value, an en dash, `$(...)`, a trailing backslash, an empty
  value and a colon. `-ExecutionPolicy Bypass` is kept (the operator already
  chose to run the file). Values appear on the child's command line, which
  other processes and process-creation auditing (event 4688) can read:
  never pass secrets.

### Invoke-OZO64BitRelaunch

- **Source:** BL, EL and WSD (identical apart from the marker name, the
  logger and the switch lists).
- **Parameters:** `-ScriptPath`, `-BoundParameters`, `-MarkerName`
  (mandatory; `OZO_BL_RELAUNCHED`, `OZO_WEL_RELAUNCHED`,
  `OZO_WSD_RELAUNCHED` today), `-SwitchName`, `-ValueName`, and
  `-MessageAction` (my addition, see below).
- **Returns** `[PSCustomObject]@{ ExitCode; Messages }`; each message is a
  `[PSCustomObject]` with `Level` (`Information` or `Error`) and `Text`. The
  texts are word for word the sources' (tested). The module never calls a
  logger.
- **Differences for Phase 2:**
  - **Message order.** If the script logs `Messages` after the call, the
    "relaunching" line lands in the event log after the child's own events,
    not before as today. To keep today's order exactly, pass
    `-MessageAction { Param($Level,$Text) Write-OZOLog -Message $Text -Level $Level }`
    (WSD) or the `Write-OZOProvider` equivalent (BL, EL), and don't log
    `Messages` again. Its output is discarded; an exception it throws isn't
    caught (WSD's `Write-OZOLog` never throws).
  - WSD's main block: `$ExitCode = (Invoke-OZO64BitRelaunch ... -MarkerName "OZO_WSD_RELAUNCHED" -SwitchName "Reboot","SkipNetworkAdapterReset" -MessageAction {...}).ExitCode`.
    Its own `Test-OZOWow64Process` check and `SetShouldExit` guard stay in
    the script.
  - A value that can't be passed on (a collection) now ends in the
    "Unable to start ..." error and exit 1, because the argument builder runs
    inside the same `Try`; the sources had no value that could fail.
  - Windows PowerShell only: from 32-bit PowerShell 7 it would start 64-bit
    Windows PowerShell. All three callers `#Requires -PSEdition Desktop`.
- **Security (PaulBlart):** the Sysnative path comes from
  `GetFolderPath('Windows')`, not `%windir%`. The marker is set at process
  scope, inherited by the child and every process it starts, and removed in
  a `Finally` (tested for success, start failure and argument failure). A
  marker already set to `1` refuses to relaunch and leaves it alone (loop
  guard); any other value is overwritten and then removed, as before.
  `MarkerName` must be a plain name. No `-WhatIf` on the function itself, on
  purpose: the child gets `-WhatIf` and reports what it would do.
- **Tests:** R1-R5 equivalents with `Invoke-OZOProcess` mocked, and W64a-c
  equivalents that really start SysWOW64 `powershell.exe` and relaunch
  through Sysnative (exit 0, exit 3010, a switch, `-WhatIf` and a
  dash-leading quoted value); they skip on a machine without SysWOW64.

### Test-OZOProcessScript

- **Source:** WSD (function); inline copies in AD-Active-Users-Report,
  AD-Manage-Delegations, AD-Manage-Directory-Objects and
  AD-Windows-Enumerate-Directory-Users (the same expressions).
- **Differences for Phase 2:** none. Replace the inline block with
  `If (Test-OZOProcessScript -ScriptPath $PSCommandPath) { $Host.SetShouldExit(...) }`.
  The script keeps `SetShouldExit` and `exit`. Each caller must re-test its
  exit codes from a child process (pitfalls: exit code 0 under `#Requires`).
- **Known limits, kept for identical behaviour:** it compares file names
  only (a same-named script elsewhere matches), and any argument starting
  with `-noe`, even one for the script such as `-NoEmail`, counts as
  `-NoExit` (tested and documented).

### Get-OZOPropertyValue

- **Source:** WSD (null-safe). Class-method equivalents:
  AD-Active-Users-Report `GetPropertyValue` (throws on `$null`),
  AD-Manage-Directory-Objects `GetValue`, Publish-PowerShell
  `OZOPublishUtility.GetProperty`.
- **Differences for Phase 2:**
  - **A collection value is returned whole** (`$PSCmdlet.WriteObject($v, $false)`),
    like a class method's `return`, where WSD's function unrolled it. So a
    one-item array stays an array and an empty array isn't `$null`. All of
    WSD's call sites read scalar properties, so WSD is unaffected. Assigned
    to a variable, cast, or passed to a method, it gives what a class
    method's `return` gives. **But inside `@(...)` it doesn't:** because the
    function writes the array as one object, `@(Get-OZOPropertyValue ...)`
    holds one item, the whole array, where `@([C]::GetValue(...))` held its
    items. The JSON `["x","y"]` then becomes the one value `"x y"` after
    `| ForEach-Object { [String]$_ }`, and `[]` becomes one empty item
    instead of none. Unroll it with an extra pair of parentheses,
    `@((Get-OZOPropertyValue -InputObject $o -Name "A"))`, as
    OZO-Publish-PowerShell does, or assign first and wrap the variable.
    **Verified** 2026-12-16 on 5.1 and 7 (Pshelly): `["x","y"]`, `["x"]`,
    `[]`, a string, `null`, an object and a missing key all match the class
    method with `@((...))`.
  - **Don't pass it an object that holds a secret.** Its `-InputObject` is a
    parameter, so the object's text (every property, as
    `@{SamAccountName=m; Password=...}`) is in the parameter binding that
    module logging records (event 4103); a class method binds nothing.
    AD-Manage-Directory-Objects keeps its `GetValue` method for this reason:
    its user entries hold passwords. **Verified** 2026-12-16 on 5.1 and 7
    with `Trace-Command -Name ParameterBinding` (Pshelly). Nested objects
    show only as `@{...=}` or `System.Object[]`, so a configuration's root
    doesn't expose its users' passwords, but each user entry does.
  - AD-Active-Users-Report gains null-safety (returns `$null` instead of
    throwing).
  - Calling it from a class method works (tested with a class defined at run
    time). Publish-PowerShell has no OZO prerequisite today (survey open
    question 2).
  - It reads properties, not hashtable keys, as all four copies did.

## Batch B

Written by Pshelly on 2026-12-15. More source abbreviations: **CVM**
OZO-Lab-Create-VMs, **CI** OZO-Lab-Customize-ISOs, **PRE**
OZO-Lab-Implement-Prerequisites, **PUB** OZO-Publish-PowerShell, **WIC**
OZO-Windows-Installer-Customizer. None of the source scripts was changed.

**Common to all batch B functions.** The Windows-only ones (all but
`Resolve-OZOAccountName` and `Save-OZODownload`) throw a
`PlatformNotSupportedException` ("X runs only on Windows.", error ID
`OZOWindowsOnly`) elsewhere, through the private `Test-OZOWindowsPlatform`,
which tests mock. When a caller switches, any of its tests that mock
`Get-CimInstance`, `Invoke-CimMethod`, `Get-AuthenticodeSignature` or the old
helpers at script scope must mock them with `-ModuleName OZO` instead (or
mock the new function itself). `Write-Verbose` lines now come from the module:
a script's own `-Verbose` doesn't reach module functions unless it passes
`-Verbose` on the call.

### Get-OZOPendingReboot

- **Source:** WSD `Test-OZOPendingReboot` + `Get-OZOUpdateRebootRequired`;
  PRE `TestPendingRestartKey`.
- **Returns** `[PSCustomObject]@{ RestartPending; Signals; PendingFileRename }`.
  `Signals` is always a `String[]` (empty when none), in the order
  "Component Based Servicing", "Windows Update", "Computer rename". The
  checks are WSD's exactly: the agent (`Microsoft.Update.SystemInfo`) is
  asked first, and the Windows Update key is read only when the agent throws;
  names compared without regard to case; a PendingFileRenameOperations value
  of only empty strings counts as none.
- **WSD (Phase 2):** keep the logging and `New-OZOTaskResult` around it:
  `$Pending = Get-OZOPendingReboot`; if `$Pending.PendingFileRename`, log its
  Information line; if `$Pending.RestartPending`, log "Detected a pending
  reboot: " + ($Pending.Signals -join ", ") and return the result with
  `-Signals $Pending.Signals`. A key that exists but can't be read still
  throws, as in WSD.
- **PRE (Phase 2):** `@((Get-OZOPendingReboot).Signals | Where-Object { $_ -in "Component Based Servicing","Windows Update" }).Count -gt 0`.
  Not identical: PRE read only the Windows Update key; the agent now answers
  first, so a stale key that the agent contradicts no longer warns (and the
  reverse). PRE treated a key it couldn't read as absent; `Test-Path` does
  the same for that check, but the computer-name reads (which PRE didn't do)
  throw on a read failure, so wrap the call if the warning must never stop
  the script.

### Get-OZODesktopUserSid

- **Source:** CVM, CI and PRE `GetDesktopSids` + `TestSidFormat` (the same
  logic; PRE's is an instance method).
- **Differences for Phase 2:**
  - Writes each SID to the pipeline. Class callers write
    `[String[]] $DesktopSids = @(Get-OZODesktopUserSid)`; without `@()` an
    empty result is `$null` and `.Count` throws under strict mode.
  - The Windows folder comes from `GetFolderPath('Windows')`, not
    `$Env:SystemRoot`.
  - The SID check (private `Test-OZOSidFormat`) uses `\A...\z`. PRE's used
    `^...$`, which also accepts a trailing line feed (latent in PRE only;
    WMI doesn't return one).
  - An owner result with no `ReturnValue` is refused (the sources'
    `[Int32]$null` is 0, which accepted it). Real `GetOwnerSid` always sets it.
- **Kept:** `-WhatIf:$false -Confirm:$false` on `Invoke-CimMethod` (tested);
  any unreadable or malformed owner makes the result empty, never a guess.

### Get-OZOUserDownloadsPath

- **Source:** CVM `GetDownloadsDirectory` + `GetLinkProblem`, CI
  `GetDownloadsDirectory`, PRE `GetProfilePath` + the check in `FindDownloads`.
- **The copies' link handling differed:**
  - CVM returned a linked path and its caller refused it with
    `GetLinkProblem`; a missing folder returned "" (the caller warned and
    used the running account's folder).
  - **CI had no link check:** it returned `<profile>\Downloads` unchecked,
    and its caller tested `Test-Path`, which follows a junction. An elevated
    CI run could write ISOs through a junction the desktop user planted in
    their own Downloads folder. Switching CI fixes that (see For PaulBlart).
  - PRE treated missing, unreadable and linked alike ("doesn't exist, can't
    be read or is a link").
- **Chosen behaviour:** returns the path only for a real folder that isn't a
  reparse point. Nothing (verbose reason) for no profile, a WMI failure, no
  Downloads, or a file named Downloads. A link, a dangling junction included,
  or a folder whose attributes can't be read writes a non-terminating error,
  IDs `OZODownloadsPathIsLink` (SecurityError) and
  `OZODownloadsPathUnchecked` (ReadError), with `TargetObject` = the path,
  and returns nothing. So the default (Continue) is fail-safe: the caller sees
  nothing and falls back.
- **Drop-ins:** CVM: `Try { $Dir = Get-OZOUserDownloadsPath -Sid $Sid -ErrorAction Stop } Catch { <its refusal message using $_.TargetObject> }`.
  PRE: the same, keeping its one message. CI: `-ErrorAction Stop` and refuse,
  or `-ErrorAction SilentlyContinue` and keep its fallback warning; that
  choice changes operator behaviour, so it's the human's.
- **Not identical:** the SID is validated by the parameter
  (`ValidatePattern '\AS-1-[0-9-]+\z'`; CI returned "" for a bad SID). Don't
  use `-ErrorVariable` to detect a refusal: it also collects the exceptions
  the function catches (pitfalls); use the error IDs.
- **Limits, as the sources:** checks the Downloads folder only, not the
  profile folder; a moved (redirected) Downloads folder isn't followed; the
  check is made once (time of check to time of use).

### Resolve-OZOAccountName

- **Source:** CVM, CI and PRE `GetAccountName` (identical).
- **Differences for Phase 2:** none in results. New: pipeline input, `$null`
  accepted (returns ""), and the reason for a fallback goes to verbose.

### Test-OZOModuleSignature

- **Source:** WSD `Test-OZOModuleSignature`. Uses batch A's
  `Get-OZOPropertyValue`. Same parameters and positions, same objects and
  Detail texts.
- **Differences for Phase 2:**
  - The folder itself is checked too: a linked `-Path` adds a Fail row
    ("Link or junction"). WSD already fails that case through
    `Get-OZOReparsePoint`, so its outcome doesn't change.
  - A signature that can't be read is a Fail row "Unable to read the
    signature: ..." WSD wrote a non-terminating error and then a row
    "Status ; signer none; timestamped False".
- **Verified:** `Get-ChildItem -Recurse` doesn't descend into a junction on
  5.1 or 7 (lists the link only), so files behind a link aren't reported.

### Test-OZOMicrosoftSignature

- **Source:** PRE `TestAdkInstaller` (CN, O and issuer; Status first). PUB
  `IsMicrosoftSigned` (O only, took a Signature object). WIC (Status only).
- **Returns** `[PSCustomObject]@{ Valid; Reason }`; Reason is "" when Valid.
  Parameters: `-Path` (position 0, read with `-LiteralPath`) and
  `-CommonName` (position 1, default "Microsoft Corporation", matched
  literally, case-insensitive). A missing or unreadable file returns Valid
  False ("its Authenticode signature can't be read (...)."), never throws.
- **Real signers on this computer, 2026-12-15** (why `-CommonName` exists):
  ADK `oscdimg.exe` and `pwsh.exe`: CN=Microsoft Corporation. Windows' own
  files (`powershell.exe`, `explorer.exe`, catalog-signed): CN=Microsoft
  Windows. SDK `signtool.exe`: CN=Microsoft Windows Kits Publisher. All have
  O=Microsoft Corporation and a Microsoft issuer.
- **PRE (Phase 2):** `$Check = Test-OZOMicrosoftSignature -Path $Path; If ($Check.Valid -eq $false) { return $Check.Reason }`,
  then its product-name check. Status reason word for word; the signer
  reason now also names the issuer ("it is signed by '...', issued by '...',
  not Microsoft Corporation."); a read failure is a reason, not an exception.
- **PUB (Phase 2): don't switch with the default.** It would refuse
  `signtool.exe`. Use `-CommonName "Microsoft Corporation","Microsoft Windows Kits Publisher"`;
  nuget.exe's CN wasn't checked (not installed here): check it first.
  Its calls become `(Test-OZOMicrosoftSignature -Path $NuGet).Valid`.
- **WIC (optional):** oscdimg.exe passes the default; switching makes the
  check stricter and changes its warning text.

### Save-OZODownload

- **Source:** PRE `Save-OZOLabDownload`, `New-OZOLabHttpClient` and
  `Copy-OZOLabStream`. The last two are private (`New-OZODownloadClient`,
  `Copy-OZODownloadStream`); tests mock the client factory.
- **Kept:** same positions (Uri 0, OutFile 1, Activity 2) and
  `-ShowProgress`; https on every hop, checked before the request; 301, 302,
  303, 307 and 308 followed, a relative Location resolved; streamed with
  `ResponseHeadersRead`; progress at most every 0.5 s, none without
  `-ShowProgress`; no timeout; HTTP errors throw; an existing file is
  replaced. The refusal message is word for word.
- **Differences for Phase 2:**
  - `-MaximumRedirection` (0-100, default 10, as before). "Too many
    redirects downloading '...'" now adds "; the limit is N."
  - `-UserAgent`; the default is `OZO-PowerShell-Module/<version>`. **PRE
    must pass `-UserAgent "ozo-lab-implement-prerequisites/1.0.0"`** to send
    what it sends today.
  - `-ExpectedSha256` (64 hex, either case) hashes while streaming and on a
    mismatch deletes the file and throws "The SHA-256 hash of the download
    from '<uri>' is X, not Y." PRE's `InvokeDownload` may keep its own
    `Get-FileHash` and log lines, or pass `-ExpectedSha256` (its log line
    and error text would change).
  - **A failed download deletes the file it opened** (the source left a
    partial file; PRE deletes its `.partial` itself, so no change for PRE).
    A file that was already at OutFile is gone after a failure, as it was
    truncated before.
  - A relative OutFile is resolved from the PowerShell location (the
    source's .NET call used the process's folder); a non-file-system path
    throws `ArgumentException` before any request. PRE passes full paths.
  - A first address that isn't absolute gets the "isn't an https address"
    refusal instead of a `UriFormatException`.
- **Security (for PaulBlart):** no WhatIf on purpose (as `Invoke-OZOProcess`:
  under a script's `-Confirm`, `$ConfirmPreference` would prompt again
  inside); callers wrap `ShouldProcess`, as PRE does. URIs appear in error
  messages: no tokens in URIs. OutFile is opened through any link in its
  path: callers choose an administrators-only folder, as PRE's
  `GetTempDirectory` does. `Add-Type -AssemblyName System.Net.Http` loads an
  assembly and compiles nothing, so the elevated-5.1 TEMP pitfall doesn't
  apply. TLS is the operating system's default, as before.
- **After PaulBlart's review (Pshelly, 2026-12-15):** a body whose length
  differs from Content-Length now fails and is deleted (L1). In Windows
  PowerShell 5.1 the function refuses to run while
  `[System.Net.ServicePointManager]::ServerCertificateValidationCallback` is
  set, unless `-AllowCustomCertificateValidation` is given (L2; verified that
  5.1's HttpClient obeys the callback and 7's ignores it). No script in
  Orchestrator sets the callback, so PRE is unaffected.

### Tests (batch B)

One file per function in `Tests/Unit/`, plus `Module.Tests.ps1` rows (public
API and docs pending, as batch A). All external systems are mocked: CIM
through client-only `Win32_Process` instances (`New-CimInstance -ClientOnly`,
which the real `Invoke-CimMethod` parameter accepts), registry through the
private helpers (which are tested against `TestRegistry:`), COM through a
private helper, HTTP through a fake client. Real, local-only checks: unsigned
files and Windows' own `powershell.exe` signature, SID translation of
well-known and the current account, junctions in TestDrive. The download
tests port PRE's `Download.Tests.ps1` cases. Run 2026-12-15: 678 passed,
0 failed, 1 skipped (the existing service-only test) on 7.6 and on 5.1;
PSScriptAnalyzer 0 findings at every severity.

## Pitfall to add to the shared file (moved to powershell-pitfalls.md 2026-12-15)

`powershell.exe -File` (and `pwsh -File`) reads a separate argument that
starts with a dash (or en dash) as a parameter name, so
`-Name "-Restart"` fails with "Missing an argument". `-Name:"-Restart"`
binds it, but `-Name:""` binds nothing (the parameter keeps its default),
so pass an empty value as `-Name ""`. Verified on 5.1.26100 and 7.6,
2026-12-15.

## Pitfalls to add to the shared file (batch B; moved to powershell-pitfalls.md 2026-12-15)

- **A missing path's `[System.IO.DirectoryInfo]::new($p).Attributes` is -1,
  without an exception,** and for a link (a dangling junction too) it is the
  link's own attributes (`Directory, ReparsePoint`). So it checks for a link
  and for "nothing there" with no `try`, unlike `[System.IO.File]::GetAttributes`,
  which throws `FileNotFoundException`, and that caught exception would still
  land in a caller's `-ErrorVariable`. Verified on 5.1 and 7.6, 2026-12-15
  (Pshelly, OZO).
- **A test junction must not point at a folder that contains it.** A
  `Downloads` junction aimed at the TestDrive root made a loop; Pester's
  TestDrive cleanup followed it and failed the container with "Framework
  failed" and an endlessly repeated path. Point junctions at a sibling
  folder. Verified on 7.6, 2026-12-15 (Pshelly, OZO).
- **Microsoft signs with several common names:** Windows' own files are
  `CN=Microsoft Windows` (usually catalog-signed), the Windows SDK's
  `signtool.exe` is `CN=Microsoft Windows Kits Publisher`, and the ADK and
  PowerShell 7 are `CN=Microsoft Corporation`; all have
  `O=Microsoft Corporation` and a Microsoft issuer. A check that demands
  `CN=Microsoft Corporation` refuses Windows' own files and signtool.
  Verified on this workstation's files, 2026-12-15 (Pshelly, OZO).
- **Running `Invoke-Pester` inside Claude Code's PowerShell tool runs it in a
  `-NonInteractive` host,** so tests that read `GetCommandLineArgs()` see
  `-NonInteractive` (OZO's `Invoke-OZO64BitRelaunch` R2 failed that way). Run
  suites with `pwsh -NoProfile -File <runner>` (and `powershell.exe -File`).
  Verified on 7.6, 2026-12-15 (Pshelly, OZO).
- **When a test mocks the function that runs `Add-Type -AssemblyName`,** a
  type literal such as `[System.Net.Http.HttpCompletionOption]` in the
  caller fails on 5.1 ("Unable to find type"): load the assembly in every
  function that names its types. Verified on 5.1, 2026-12-15 (Pshelly, OZO).
- **.NET Framework's `[System.IO.Path]::Combine` throws "Illegal characters
  in path"** for characters such as NUL (and `|` or `<`) that .NET accepts,
  so it needs to be inside the `try` too on 5.1. Verified on 5.1,
  2026-12-15 (Pshelly, OZO).