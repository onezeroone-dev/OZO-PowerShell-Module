# Test audit of OZO 1.11.0 (Contesta, 2026-12-21)

**Status:** Done. Her report as written. B1, B2 and the missing tests were dealt with on 2026-12-21; see [the second round](review-1.11.0-round-2.md).

**Verdict: Green but hollow. Not ready to release.**
- Both editions pass.
- The audit found two defects the suite can't see: B1 (stdin byte order mark on 5.1) and B2 (an orphaned descendant survives a time-out).
- One assertion is hollow (H1), one test only works on some consoles (H2), and several documented promises are untested.
- The core is well tested: time-out, tree kill, Ctrl+C, stdout kept after a time-out, exit codes, UTF-8, the pipe deadlock and working folder. Every mutant of those died.

## Official run
`development` at `36a43e2`, tree clean before and after. Windows 11 26300, from the repo root, not elevated.

| Command | Runtime | Result | Exit |
|---|---|---|---|
| `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` | 7.6.11 | `Tests Passed: 795, Failed: 0, Skipped: 4, Inconclusive: 0, NotRun: 0` (69.5 s) | 0 |
| `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1` | 5.1.26100.10248 | `Tests Passed: 796, Failed: 0, Skipped: 3, Inconclusive: 0, NotRun: 0` (130.8 s) | 0 |

- 5.1 was started with `env -u PSModulePath`, per the shared pitfalls. One run each, no reruns.
- Skips, all with reasons, none in the new tests:
  - Both editions: the Downloads symlink test (needs elevation or Developer Mode), and the `Get-OZOUserInteractive` non-interactive process test.
  - 7 only: two `Save-OZODownload` certificate callback tests that apply to 5.1.
  - 5.1 only: one `Save-OZODownload` callback test that applies to 7.
- PSScriptAnalyzer with the repo settings: 0 findings.

## Findings

**B1, broken (code, 5.1 only): the child's stdin isn't empty when the console input is UTF-8.** `OZO/OZO.psm1`, `StandardInput.BaseStream.Close()` and its comment.
- After `chcp 65001`, or `[Console]::InputEncoding = [Text.Encoding]::UTF8`, the child reads `EF BB BF` before the end. Code page 437 gives 0 bytes; 7 always gives 0.
- Likely cause (inferred): .NET Framework writes the mark inside `Process.Start`, so closing the base stream afterwards is too late.
- Effect: a prompt reads a junk answer instead of end of input, contrary to the help. `set /p` in cmd took it as a value.
- Possible fix: an input encoding without a preamble around `Start`, then restore it. I verified that `UTF8Encoding($false)` set beforehand gives 0 bytes; the restore and its side effects are untested.
- Test: G10. It fails on today's code in 5.1, as a regression test should. **Pshelly.**

**B2, broken (code or docs): a time-out doesn't stop "every program it started".** `Stop-OZOProcessTree`, `taskkill /T`; also `Documentation/Invoke-OZOCapturedProcess.md` Description, the help and CHANGELOG 1.11.0.
- Probed in both editions: program starts cmd, cmd starts ping and exits, then the time-out. `TimedOut` was True after about 17 s (12 s limit plus the 5 s drain), and ping was still alive.
- Cause (inferred): `taskkill /T` follows parent links, and the dead middle process breaks the chain. Ctrl+C uses the same helper, so expect the same there (not probed).
- **The human decides:** use a Windows job object, or narrow the wording to something like "programs whose parent is still running".
- Test if fixed: that same setup, then `Wait-Gone -Id $Id | Should -BeTrue`. If only the docs change, pin the limit in Notes. **Pshelly, Commela.**

**H1, hollow:** `Tests/Unit/Invoke-OZOCapturedProcess.Tests.ps1`, "sets, empties and removes variables for the program only".
- The "empties" part prints `[]` whether the variable is empty or missing. Mutant E3 (empty removes it) survived.
- Fix: G7.

**H2, hollow on most consoles:** same file, "gives the program an empty, ended standard input".
- Its comment says it catches a byte order mark. It can't unless the console is already UTF-8, which is how B1 got through. Mutant S2 survived in both editions.
- Fix: G10.

**Missing, worth adding before release:**
- **M1:** stderr after a time-out is never checked, and no test has a program that never stops writing (O2, T12b). G1.
- **M2:** output arriving after the program exits. Removing the 5 s drain survived (O4). G9.
- **M3:** stderr when a grandchild holds the outputs (O8), and the "about five seconds" (a 30 s drain passed, O5). G8.
- **M4:** the time limit once the program has closed its outputs (T11). G2.
- **M5:** no console sharing (N1), the "without a window" promise. G5.

**Missing, small:**
- **M6:** negative `TimeoutSeconds`, and the default of 0 (T13, T14). G3.
- **M7:** NUL in a variable name (E6). G4.
- **M8:** README licence line, header URL and `LicenseUri` (L4, L2, L7). G6, G11.

**Notes:**
- `Process.Kill` fallback untested (T9 survived): `taskkill` is found by full path, so it can't be faked cleanly. Acceptable.
- "throws when the program doesn't exist" accepts any exception. Tighten it by checking that `InnerException` is `System.ComponentModel.Win32Exception` (true in both editions).
- `OZO/OZO.psm1:999`: `# Invoke-OZOProcess function` now sits above the private `Resolve-OZOWorkingDirectory`; the functions were inserted under it.
- Licence hash test is sound. gnu.org was unreachable, so I didn't confirm the hash there. The text matches choosealicense.com's copy, ignoring whitespace.

## Tests to add
All ran in a scratch copy. On unmodified code all pass in 7; in 5.1 all pass except G10 (B1). They use the file's own `Invoke-Captured` and `$script:Cmd`.

```powershell
It "G1 stops a program that never stops writing, and keeps the text of both outputs" {
    $Clock = [Diagnostics.Stopwatch]::StartNew()
    $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 5 } -Code '[Console]::Out.Write("OUT"); [Console]::Error.Write("ERR"); $Watch = [Diagnostics.Stopwatch]::StartNew(); While ($Watch.Elapsed.TotalSeconds -lt 40) { [Console]::Out.Write("o" * 1000); [Console]::Error.Write("e" * 1000) }'
    $Clock.Elapsed.TotalSeconds | Should -BeLessThan 30
    $Result.TimedOut | Should -BeExactly $true
    $Result.StandardOutput.Contains("OUToooo") | Should -BeTrue
    $Result.StandardError.Contains("ERReeee") | Should -BeTrue
}
It "G2 stops a program that closed its outputs and kept running" {
    $Code = 'Add-Type -Namespace OZOTest -Name Handle -MemberDefinition ''[DllImport("kernel32.dll")] public static extern System.IntPtr GetStdHandle(int n); [DllImport("kernel32.dll")] public static extern bool CloseHandle(System.IntPtr h);''; [Console]::Out.Write("early"); ForEach ($n in -11, -12) { $null = [OZOTest.Handle]::CloseHandle([OZOTest.Handle]::GetStdHandle($n)) }; Start-Sleep -Seconds 40'
    $Clock = [Diagnostics.Stopwatch]::StartNew()
    $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 10 } -Code $Code
    $Clock.Elapsed.TotalSeconds | Should -BeLessThan 30
    $Result.TimedOut | Should -BeExactly $true
    $Result.StandardOutput | Should -BeExactly "early"
}
It "G3 refuses a negative time limit and has no limit by default" {
    { Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -TimeoutSeconds -1 } | Should -Throw -ErrorId "ParameterArgumentValidationError,Invoke-OZOCapturedProcess"
    $Parameter = (Get-Command -Name Invoke-OZOCapturedProcess).ScriptBlock.Ast.Body.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq "TimeoutSeconds" }
    $Parameter.DefaultValue.Value | Should -BeExactly 0
}
It "G4 refuses a variable name with a NUL" {
    { Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -Environment @{ "A$([Char]0)B" = "x" } } | Should -Throw -ExceptionType ([System.ArgumentException]) -ExpectedMessage "Not a valid environment variable name*"
}
It "G5 doesn't share this console with the program" {
    $Type = '[DllImport("kernel32.dll")] public static extern uint GetConsoleProcessList(uint[] l, uint n);'
    $Here = Add-Type -Namespace OZOTest -Name ConsoleHere -MemberDefinition $Type -PassThru
    $List = New-Object -TypeName "System.UInt32[]" -ArgumentList 64
    If ($Here::GetConsoleProcessList($List, 64) -eq 0) { Set-ItResult -Skipped -Because "this process has no console to share"; return }
    $Result = Invoke-Captured -Code ('$c = Add-Type -Namespace OZOTest -Name ConsoleChild -MemberDefinition ''' + $Type + ''' -PassThru; $l = New-Object UInt32[] 64; $null = $c::GetConsoleProcessList($l, 64); [Console]::Out.Write($l -contains ' + $PID + ')')
    $Result.StandardOutput | Should -BeExactly "False"
}
It "G7 sets a variable to nothing rather than removing it" {
    $env:OZO_TEST_EMPTY = "parent"
    Try {
        $Result = Invoke-Captured -Splat @{ Environment = @{ OZO_TEST_EMPTY = "" } } -Code '$v = [Environment]::GetEnvironmentVariables(); [Console]::Out.Write([String]$v.Contains("OZO_TEST_EMPTY") + "|[" + $v["OZO_TEST_EMPTY"] + "]")'
        $Result.StandardOutput | Should -BeExactly "True|[]"
    } Finally { Remove-Item -Path "Env:\OZO_TEST_EMPTY" -ErrorAction SilentlyContinue }
}
It "G8 keeps standard error so far when a grandchild still holds the outputs" {
    $Code = '[Console]::Error.Write("problem"); $Info = New-Object Diagnostics.ProcessStartInfo("' + $script:Cmd + '", "/d /c ping -n 20 127.0.0.1"); $Info.UseShellExecute = $false; $null = [Diagnostics.Process]::Start($Info); [Environment]::Exit(9)'
    $Clock = [Diagnostics.Stopwatch]::StartNew()
    $Result = Invoke-Captured -Code $Code
    $Clock.Elapsed.TotalSeconds | Should -BeLessThan 18
    $Result.ExitCode | Should -Be 9
    $Result.StandardError.Contains("problem") | Should -BeTrue
}
It "G9 waits for the last output of a grandchild that ends soon after the program" {
    $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 60 } -Code ('$Info = New-Object Diagnostics.ProcessStartInfo("' + $script:Cmd + '", "/d /c ping -n 4 127.0.0.1 >nul & echo late"); $Info.UseShellExecute = $false; $null = [Diagnostics.Process]::Start($Info); [Environment]::Exit(9)')
    $Result.ExitCode | Should -Be 9
    $Result.StandardOutput | Should -BeExactly "late`r`n"
}
It "G10 sends no byte order mark when the console's input encoding is UTF-8" {
    $Before = [Console]::InputEncoding
    Try {
        [Console]::InputEncoding = [Text.Encoding]::UTF8
        $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 60 } -Code '$s = [Console]::OpenStandardInput(); $n = 0; While ($s.ReadByte() -ne -1) { $n++ }; [Console]::Out.Write($n)'
    } Finally { [Console]::InputEncoding = $Before }
    $Result.StandardOutput | Should -BeExactly "0"
}
```
For `Module.Tests.ps1`:
```powershell
# G6, README text read whole
$Readme | Should -Match "version 3 only \(GPL-3\.0-only\)\]\(LICENSE\)"
$Readme | Should -Match "sections 15 and 16"
# G11; $Head is already in the "Licence notice" test
$Head[4] | Should -BeExactly "# https://www.gnu.org/licenses/gpl-3.0.html"
$script:Manifest.PrivateData.PSData.LicenseUri | Should -BeExactly "https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/LICENSE"
```
- G2 proves its point in 7 only. In 5.1 it passes, but T11 still survives there; I didn't find out why.
- G1 collects tens of MB in memory.

## Mutants
Scratch copy, a fresh process each. Same result in both editions unless stated. Function mutants ran against the function's own test file, licence mutants against `Module.Tests.ps1`.

**Killed by the current suite (32):**
- **Time-out:** T1 never fires; T2 `taskkill` without `/T`; T3 kills the program only; T4 `TimedOut` not set; T5 exit code returned; T6 seconds read as ms; T7 no stop; T10 `taskkill` missing.
- **Output:** O1 stdout lost on time-out; O3 reads stdout first; O6 endless drain; O7 streams swapped.
- **Environment:** E1 null ignored; E2 null sets empty; E4 changes the parent; E5 no name check; E7 loses an inherited variable.
- **Exit code:** X1 always 0; X2 sign lost.
- **Encoding:** C1 stdout; C2 stderr; C3 both lines dropped.
- **Folder:** W1 ignored; W2 passed raw.
- **Other:** P1 missing program swallowed; S1 stdin left open; F1 no stop on Ctrl+C; F2 Ctrl+C kills the program only.
- **Licence:** L1 one word changed; L3 SPDX "or later"; L5 manifest GPL-2; L6 root `LICENSE` only; L8 header "or later".

**Survived the suite, killed by a proposed test:**
- E3 by G7; E6 by G4; N1 by G5; O2 by G1; O4 by G9; O5 and O8 by G8; T13 and T14 by G3; L2 and L7 by G11; L4 by G6.
- T11 by G2, in 7 only.
- T12b (limit checked only when no output arrives) by G1. I ran it only against the proposed tests, not the current suite.
- S2 (closes the stdin writer): in 5.1, G10 fails with or without the mutant until B1 is fixed. In 7 it's equivalent.

**Survived, accepted:** T8 no drain after a time-out (only text still in the pipe at the kill is at stake; no reliable test); T9 no `Kill` fallback; T12 limit skipped while a read is complete (too weak, replaced by T12b).

## Coverage
- **Read in full:** the 1.11.0 diff of `OZO.psm1`, `OZO.psd1` and `Tests`; both changed test files; the new docs page; `KNOWLEDGE.md`; `STATUS.md`; `Invoke-OZOProcess.Tests.ps1`.
- **Not read or tested:** older functions (as asked), an elevated run, live mail tests, a real Ctrl+C keypress (the suite uses `PowerShell.Stop()`).
- Only my own scratch folder and temp files were removed. Repo untouched. The mutants aren't in `KNOWLEDGE.md`, and the standards tracker isn't updated; both are yours.

## For Pshelly
B1, B2 (if fixed in code), H1, H2, M1 to M8, and the misplaced comment at `OZO.psm1:999`. I need to re-run after the fixes.

## For Commela
- B2 wording in the docs page, help and CHANGELOG, if the human chooses to document the limit.
- The help's "reads the end of the input instead of waiting" is false on 5.1 with a UTF-8 console until B1 is fixed.

## For the shared pitfalls file
Extends `powershell-pitfalls.md:1662`: on 5.1 with a UTF-8 console, closing `StandardInput.BaseStream` right after `Start` doesn't stop the byte order mark. Verified 2026-12-21, 5.1.26100.10248.

One voice was only miming, and two were off key; the rest of the choir really sings.
