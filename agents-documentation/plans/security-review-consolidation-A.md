# Security review: consolidation batch A (OZO 1.10.0)

Reviewer: PaulBlart, 2026-12-15. Read-only review of the uncommitted
`development` working tree, `OZO/OZO.psm1`. Fixes are Pshelly's to write.

**Scope:** `Test-OZOWow64Process`, `ConvertTo-OZOQuotedArgument`,
`Invoke-OZOProcess`, `Get-OZORelaunchArgument`, `Invoke-OZO64BitRelaunch`,
`Test-OZOProcessScript`, `Get-OZOPropertyValue`, and the private helper
`Test-OZOHostNonInteractive` (read its tables and loop head only). Batch B
was not reviewed.

**Result:** 0 critical, 0 high, 0 medium, 2 low, 5 informational.

## Threat model (short)

The main caller, OZO-Windows-Support-Doctor (WSD), runs as SYSTEM from
Intune or ConfigMgr and may start in 32-bit Windows PowerShell. It relaunches
itself in 64-bit PowerShell, passing its own switches and string values on the
command line. The relaunch is worth attacking because it turns a SYSTEM
process's parameters into a new SYSTEM process's command line. Realistic
attackers: a less-privileged local user who can influence a value the script
passes on, or who can write somewhere the SYSTEM process reads (executable
search path, working folder, module path, the script file itself). Anyone who
controls the environment or the command line of the SYSTEM parent is already
an administrator and isn't counted.

## What I verified by running it

Round trips through `Get-OZORelaunchArgument` into a real child
`powershell.exe -File` on 5.1 and on 7, with a `[String]$Name` and
`[Switch]$Restart` child. Every value came back unchanged as `$Name` and
`-Restart` stayed False for: `x<LF>-Restart`, `x" -Restart`,
`x<TAB>-Restart`, `x<CR><LF>-Restart -Name:y`, `-Restart`,
`x"<LF> -Restart "`, `a\`. **No argument injection found.** The one
corruption found is L1 below.

Also verified: `[Environment]::GetFolderPath('Windows')` still returns
`C:\WINDOWS` with `windir` and `SystemRoot` set to `C:\Evil` (5.1 and 7);
`PSObject.Properties['S*']` doesn't expand wildcards; Get-OZOPropertyValue
under `Set-StrictMode -Version Latest` returns `$null` for a missing property.
The test scratch folder was deleted afterwards.

## Low

### L1. Trailing-newline gap in three regexes (`$` instead of `\z`)

- **Where:**
  - `OZO/OZO.psm1:46` (ConvertTo-OZOQuotedArgument, `'(\\+)$'`)
  - `OZO/OZO.psm1:305-306` (Get-OZORelaunchArgument, `ValidatePattern` on SwitchName and ValueName)
  - `OZO/OZO.psm1:588-590` (Invoke-OZO64BitRelaunch, `ValidatePattern` on MarkerName, SwitchName and ValueName)
- **Weakness:** CWE-185 (incorrect regular expression). In .NET, `$` matches
  at the end **or before a final newline**.
- **What happens (verified on 5.1 and 7):**
  - A value ending in backslash then newline (`x\<LF>`) is quoted as
    `"x\\<LF>"`; the child reads `x\\<LF>`, one backslash too many. The
    backslashes aren't before a quote, so they're taken literally. Quiet data
    corruption, not injection.
  - A name with a trailing newline passes validation:
    `-SwitchName "Reboot<LF>"` gives `... -File "C:\x.ps1" -Reboot<LF>`, an
    unquoted newline on the command line. CreateProcess and
    CommandLineToArgvW treat only space and tab as separators, so this didn't
    add an argument, but the notes' claim that "a name can't inject
    arguments" rests on a pattern that is looser than it looks.
- **Who could exploit it:** names are constants in the calling script, so
  nobody realistic; values come from the operator or deployment tool. Hence
  Low.
- **Fix direction:** use `\z` (true end of string) in all five patterns:
  `'(\\+)\z'` and `'^[A-Za-z_][A-Za-z0-9_]*\z'`. The NUL check
  `'^[^\x00]*$'` is fine as it is (a NUL anywhere still fails), but `\z`
  there too keeps the file consistent.
- **Tests (must fail on today's code):** round trip of `"x\`n"` through a
  real child must return the same string; `Get-OZORelaunchArgument
  -SwitchName "Reboot`n"` and `Invoke-OZO64BitRelaunch -MarkerName "X`n"`
  must throw a parameter-binding error.
- **Status: fixed** (Pshelly, 2026-12-15). All six patterns now end in `\z`,
  the NUL check included. New tests, each failing on the old code: quoting
  `x\<LF>` gives `"x\<LF>"`; `x\<LF>` and `x\<CR><LF>` round-trip through a
  real child (ConvertTo-OZOQuotedArgument) and bind unchanged in a real
  child script (Get-OZORelaunchArgument); `Reboot<LF>` is refused as
  SwitchName and ValueName, and `X<LF>` as MarkerName, SwitchName and
  ValueName of Invoke-OZO64BitRelaunch.

### L2. `-ExecutionPolicy Bypass` can loosen the policy the parent ran under

- **Where:** `OZO/OZO.psm1:312` (Get-OZORelaunchArgument).
- **Weakness:** CWE-269-adjacent policy downgrade; strictly, Microsoft says
  execution policy isn't a security boundary (about_Execution_Policies,
  from memory, not re-read today).
- **Attack path:** a machine or deployment tool sets `AllSigned` by a scope
  below Group Policy (local machine policy, or ConfigMgr's client setting
  passing `-ExecutionPolicy AllSigned`). The signed script starts in 32-bit,
  the function checks the file exists, then starts the 64-bit child with
  `Bypass`. Someone who can write the script file between the two starts
  gets unsigned code run as SYSTEM, which `AllSigned` would have refused.
  A `MachinePolicy` or `UserPolicy` (Group Policy) setting still wins over
  the process scope, so GPO-enforced `AllSigned` is unaffected (from memory).
- **Likelihood:** low. It needs write access to the script's folder, which
  for Intune (IME cache) and ConfigMgr (ccmcache) is administrators and SYSTEM
  only, plus a non-GPO `AllSigned`. Intune itself normally runs with Bypass.
- **Fix direction (light, no friction):** pass the parent's effective policy
  instead of a fixed `Bypass`: `-ExecutionPolicy (Get-ExecutionPolicy)`.
  Under Intune that is still `Bypass`; under `AllSigned` the child keeps
  checking the signature. If the effective policy is `Undefined`, fall back
  to `Bypass` or omit it. This changes the command line text, so WSD's
  exact-text test and the notes' "reproduces all three sources exactly"
  would need updating; Pshelly should say whether that's acceptable for
  backwards compatibility, and the consultant may want the human's view.
  Accepting the risk as is would also be reasonable.
- **Test:** with `HostArgument` / effective policy `AllSigned`, the built
  command line contains `-ExecutionPolicy AllSigned`, not `Bypass`.
- **Status: fixed as opt-in** (Pshelly, 2026-12-15; the consultant's
  decision, for backwards compatibility). The default stays
  `-ExecutionPolicy Bypass`, so WSD's exact-text test and the notes' "reproduces
  all three sources exactly" still hold. A new switch, `-InheritExecutionPolicy`,
  on both Get-OZORelaunchArgument and Invoke-OZO64BitRelaunch passes
  `Get-ExecutionPolicy` (the effective policy) instead, or no
  `-ExecutionPolicy` when it is `Undefined`; the help says when to use it.
  Tests: mocked policies (AllSigned, RemoteSigned, Restricted, Unrestricted,
  Bypass, Undefined) give the expected command line; without the switch, or
  with `:$false`, it stays Bypass and never reads the policy; a real child
  given the AllSigned command line refuses the unsigned script; and from real
  32-bit 5.1 started with `-ExecutionPolicy RemoteSigned`, the 64-bit child
  reports `Bypass` by default and `RemoteSigned` with the switch (W64d). The
  real-policy tests skip when Group Policy sets the policy. Whether WSD should
  turn the switch on is the consultant's and the human's call.

## Informational

### I1. Marker variable: spoofing only causes a refusal

`OZO/OZO.psm1:608`. A parent that sets the marker to `1` makes the script
stop with exit 1 instead of relaunching; it can't make the script run in
32-bit. Only whoever starts the SYSTEM process controls its environment, and
they're already an administrator, so this is at most a self-inflicted denial
of service. Any other value is overwritten and removed, as designed. The
marker is inherited by every process the 64-bit child starts while it runs;
harmless with unique names per script. No change needed.

**Status: left**, as recommended.

### I2. PowerShell path choice is sound

`OZO/OZO.psm1:620`. `GetFolderPath(Windows)` ignores `windir` and
`SystemRoot` (verified), Sysnative needs no PATH search, and .NET passes the
full path quoted with a null application name, so there is no PATH,
current-folder or "C:\Program.exe" style hijack. From a 64-bit process
Sysnative doesn't exist and the start fails closed (exit 1). Good.

**Status: left**, nothing to change.

### I3. Invoke-OZOProcess leaves hijack-resistance to the caller

`OZO/OZO.psm1:672-690`. `UseShellExecute = $false`, so no shell, no
`cmd.exe` meta-characters and no file associations. A bare `FilePath` is
resolved by CreateProcess, which searches the application's folder and the
current folder before PATH, so a bare name run as SYSTEM from a
user-writable working folder would be binary planting (CWE-427). Help
documents "give the full path" and all current callers do. If you want a
cheap guard, reject a non-rooted `FilePath`
(`[System.IO.Path]::IsPathRooted`) or warn; that would be a behaviour change
for any caller passing `gpupdate.exe` bare, so check callers first. The
child inherits the working folder (not the PowerShell location) and the whole
environment; for the relaunch that includes the 32-bit parent's expanded
`PSModulePath`, which lists `C:\Program Files (x86)\WindowsPowerShell\Modules`
(administrator-writable only, so not a privilege issue, but a 64-bit child
may load a 32-bit-installed module copy first).

**Status: left.** Rejecting a bare `FilePath` would change behaviour for any
caller that passes one, and the callers haven't been checked; the help
already says to give the full path. Worth deciding before WSD's call site is
written.

### I4. Get-OZOPropertyValue swallows getter errors

`OZO/OZO.psm1:260-267`. Under strict mode it never throws for a missing
property, the name isn't treated as a wildcard (verified), and it can't
execute code beyond the object's own getters. A ScriptProperty whose getter
throws returns `$null` silently (verified on 5.1 and 7), so a health check
could report "missing" where the truth is "error". Reliability rather than
security; mention it in the help if WSD reads computed properties.

**Status: fixed in the help** (Pshelly, 2026-12-15). `.NOTES` now says a
getter that throws also returns `$null`, and a new test pins that (one
`$null` output, no error record). Behaviour unchanged.

### I5. Test-OZOProcessScript decides only whether to call SetShouldExit

`OZO/OZO.psm1:1089-1091`. The known limits (file-name match only, any
`-noe*` argument counts as `-NoExit`) can only make a script report the
wrong exit code or skip `SetShouldExit`; no privilege or code path depends on
it. `Test-OZOWow64Process` (line 1117) reads two .NET properties and has no
attack surface.

**Status: left.** Its file-name match (`OZO/OZO.psm1`, Test-OZOProcessScript)
also ends in `$`, so a started-script path with a final newline would still
match; harmless for the same reason, and left as it is.

## Not checked

- Batch B and the rest of `OZO.psm1`; the test files (Contesta's audit is the
  right place); WSD's own call site, which isn't written yet.
- No static analysis run (PSScriptAnalyzer) and no secrets scan; this was a
  targeted review of seven functions.
- The execution-policy precedence statements in L2 are from memory.

## Files read

In full for the scoped functions: `OZO/OZO.psm1` lines 1-50, 223-382,
551-700, 1055-1118; `agents-documentation/plans/consolidation-notes.md`.
