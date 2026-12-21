# OZO 1.11.0, second round of reviews (2026-12-21)

**Status:** Done. Everything below was fixed or accepted on 2026-12-21 (`../STATUS.md`). Contesta's final run after these fixes: Green and sound, ready to release (pwsh 818 passed, 7 skipped; 5.1 822 passed, 3 skipped). Her later recommendations (help line D1, tests T2 and S1) were added.

Pshelly fixed B1 and B2 of [the first audit](test-audit-1.11.0.md) (job object built with Reflection.Emit; `[Console]._inputEncoding` swapped on 5.1). The human decided (2026-12-21): a program can't break away from the job object, and PaulBlart reviews the new code.

## Contesta: Green and sound, with conditions

- Official run at `06f4e21` plus the uncommitted diff: pwsh 7.6.11 817 passed, 4 skipped; 5.1.26100.10248 818 passed, 3 skipped; both exit 0. PSScriptAnalyzer 0 findings.
- B1 and B2 confirmed fixed by her own probes, including a real Ctrl+C (`GenerateConsoleCtrlEvent`). A program left running after a normal finish keeps running. WMI child survives, as documented.
- H1, H2, M1 to M8 closed. T11 survives in 5.1 only (accepted); S2 is now equivalent.
- About 30 mutants of the new code killed. Survivors that matter:
  - **Z1 (required):** drop `$TimedOut -eq $true -Or` from the re-stop condition (`OZO/OZO.psm1:1312`); nothing tests the re-stop after Ctrl+C interrupts a time-out. Killed by R-1.
  - **M1/M4 (recommended, 5.1):** no lock, or a lock on another object. Under 12 runspaces x 15 calls, no lock leaked a byte order mark once in 180 and left `_inputEncoding` changed. Killed by R-2.
  - Accepted: M3, M5 (lock order races, not deterministically testable; keep the comment), K5 (no `Kill` fallback). Equivalent: A5, J2, C7. Timing only: J5.
- **F1, fragile:** at 32 busy loops on 16 CPUs, two 5.1 tests failed (a cold 5.1 child starts too slowly for 5 to 8 s limits). Widened version, verified green under that load and idle, mutants still killed:
  - "stops the program and its grandchild at the time limit": limit 8 to 20 s, `BeGreaterOrEqual 20`, `BeLessThan 60`.
  - "never stops writing": 5 to 15 s, its loop 40 to 70 s, `BeLessThan 50`.
  - "closed its outputs": 10 to 20 s, `Start-Sleep -Seconds 70`, `BeLessThan 50`.
  - "orphan at the time limit": 15 to 25 s.
  - Both job-object fallback cases: 8 to 20 s.
  - Cost: about 65 s more per edition. The consultant chose to widen (the suite also runs on slower lab VMs).
- For the pitfalls file: removing the lock is observable (above). Verified 2026-12-21, 5.1.26100.10248.

### Proposed tests (ran in her scratch copy)

Place inside `Context "Stopping"` just before `Context "Job object"`. Unmodified code: pass in 5.1; in 7, R-2 skips by design.

```powershell
        It "finishes stopping everything when Ctrl+C interrupts the stop at the time limit" {
            $IdFile = Join-Path -Path $TestDrive -ChildPath "restop.txt"
            $MarkFile = Join-Path -Path $TestDrive -ChildPath "restop-mark.txt"
            $Encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes((Get-OrphanCode -IdFile $IdFile)))
            # In the second runspace only, the first stop ends just the program and then hangs, as if Ctrl+C came before the job object's turn; the next one is the real function
            $Script = {
                param($Module, $Program, $Arguments, $IdFile, $MarkFile)
                $Loaded = Import-Module -Name $Module -PassThru
                & $Loaded {
                    param($IdFile, $MarkFile)
                    $script:RealStop = ${function:Stop-OZOProcessTree}
                    $script:StopCount = 0
                    $script:StopIdFile = $IdFile
                    $script:StopMarkFile = $MarkFile
                    ${function:script:Stop-OZOProcessTree} = {
                        param($Process, $Job)
                        $script:StopCount++
                        If ($script:StopCount -gt 1) { & $script:RealStop -Process $Process -Job $Job; return }
                        While ([IO.File]::Exists($script:StopIdFile) -eq $false) { Start-Sleep -Milliseconds 100 }
                        $Process.Kill()
                        $Process.WaitForExit()
                        [IO.File]::WriteAllText($script:StopMarkFile, "interrupted")
                        Start-Sleep -Seconds 60
                    }
                } $IdFile $MarkFile
                Invoke-OZOCapturedProcess -FilePath $Program -Arguments $Arguments -TimeoutSeconds 1
            }
            $Shell = [PowerShell]::Create()
            Try {
                $null = $Shell.AddScript($Script.ToString()).AddArgument($script:OZOModulePath).AddArgument($script:PowerShell).AddArgument("-NoProfile -NonInteractive -EncodedCommand " + $Encoded).AddArgument($IdFile).AddArgument($MarkFile)
                $null = $Shell.BeginInvoke()
                $null = Wait-Text -Path $MarkFile
                $Id = [Int32](Wait-Text -Path $IdFile)
                # Prove that it outlived the interrupted stop, or the test shows nothing
                Get-Process -Id $Id -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
                $Shell.Stop()
                Wait-Gone -Id $Id | Should -BeTrue
            } Finally { $Shell.Dispose() }
        }
        It "waits for another runspace that is replacing the input encoding (Windows PowerShell)" {
            # Determine if this isn't Windows PowerShell
            If ($PSVersionTable.PSEdition -ne "Desktop") {
                Set-ItResult -Skipped -Because "only Windows PowerShell replaces the input encoding"
                return
            }
            $Shell = [PowerShell]::Create()
            $Locked = $false
            Try {
                $null = $Shell.AddScript('param($Module, $Program) Import-Module -Name $Module; "ready"; (Invoke-OZOCapturedProcess -FilePath $Program -Arguments "/d /c exit 5").ExitCode').AddArgument($script:OZOModulePath).AddArgument($script:Cmd)
                $Output = New-Object -TypeName "System.Management.Automation.PSDataCollection[PSObject]"
                [System.Threading.Monitor]::Enter([System.Console], [Ref]$Locked)
                $Handle = $Shell.BeginInvoke((New-Object -TypeName "System.Management.Automation.PSDataCollection[PSObject]"), $Output)
                $Clock = [Diagnostics.Stopwatch]::StartNew()
                While ($Output.Count -eq 0 -and $Clock.Elapsed.TotalSeconds -lt 30) { Start-Sleep -Milliseconds 50 }
                $Output.Count | Should -Be 1
                $Handle.AsyncWaitHandle.WaitOne(3000) | Should -BeFalse
                [System.Threading.Monitor]::Exit([System.Console])
                $Locked = $false
                $Handle.AsyncWaitHandle.WaitOne(30000) | Should -BeTrue
                $Output[1] | Should -Be 5
            } Finally {
                If ($Locked -eq $true) { [System.Threading.Monitor]::Exit([System.Console]) }
                $Shell.Dispose()
            }
        }
```

## PaulBlart: ready to release from the security side

0 critical, 0 high, 0 medium.

- **L1, low, fix before release (CWE-667/833):** on 5.1 the `Monitor.Enter` at `OZO/OZO.psm1:1208` waits without limit, and the clock starts at `:1213`, after it. Confirmed: with `[System.Console]` held by another thread, `-TimeoutSeconds 2` hadn't returned after 7 s and pipeline stop hung. Not an attack (needs code in the same process). Fix: `Monitor.TryEnter` with a few seconds' limit; on failure start without the swap, with a verbose message (cost: a possible byte order mark); start `$Clock` before the lock. Test: hold the lock in another runspace on 5.1 and assert that the call returns; it must fail on today's code.
- **L2, low, unverified, older than this change (CWE-367):** `taskkill /T` (`:1072`) could treat an unrelated orphan as a child through a reused dead parent's PID. Root PID is safe (handle held). No change for 1.11.0; if revisited, `Process.Kill($true)` on 7.
- **I1:** the job isn't a security boundary (a hostile child can escape via a task, service, WMI, a different parent attribute, or the start gap). Add to page and help: "The time limit is for programs you trust. It isn't a security boundary: a program that tries to can start others that aren't stopped."
- **I2:** failing open is near silent (verbose only). Acceptable; a warning would change output, so the human's decision. Not raised for 1.11.0.
- **I3:** Reflection.Emit P/Invoke may be flagged by strict endpoint products. Defender here: no block, custom scan clean. Optional docs line not added (the consultant: it would invite worry without an action for the reader).
- Checked, no finding: kernel32 resolution (fake DLL ignored), handle inheritance (flags 0), type collisions across imports, elevation and SYSTEM (by reading), hostile child without the handle, breakaway denied (safer), field swap restore, Constrained Language (the function doesn't run at all there).
