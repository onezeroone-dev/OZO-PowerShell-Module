BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # cmd.exe by full path, and the PowerShell that runs these tests
    $script:Cmd = Join-Path -Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::System)) -ChildPath "cmd.exe"
    $script:PowerShell = (Get-Process -Id $PID).Path
    # Runs a script text in a child of this edition and returns the function's result
    Function Invoke-Captured {
        Param ([String]$Code, [Hashtable]$Splat = @{})
        $Encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Code))
        Invoke-OZOCapturedProcess -FilePath $script:PowerShell -Arguments ("-NoProfile -NonInteractive -EncodedCommand " + $Encoded) @Splat
    }
    # Waits until a process has gone, for at most ten seconds, and returns whether it has
    Function Wait-Gone {
        Param ([Int32]$Id)
        $Clock = [Diagnostics.Stopwatch]::StartNew()
        While ($Clock.Elapsed.TotalSeconds -lt 10) {
            If ($null -eq (Get-Process -Id $Id -ErrorAction SilentlyContinue)) { return $true }
            Start-Sleep -Milliseconds 100
        }
        return $false
    }
    # Waits until a file has text, for at most thirty seconds, and returns the text
    Function Wait-Text {
        Param ([String]$Path)
        $Clock = [Diagnostics.Stopwatch]::StartNew()
        While ($Clock.Elapsed.TotalSeconds -lt 30) {
            $Text = Get-Content -LiteralPath $Path -Raw -ErrorAction SilentlyContinue
            If ([String]::IsNullOrWhiteSpace($Text) -eq $false) { return $Text.Trim() }
            Start-Sleep -Milliseconds 100
        }
        throw "Nothing was written to $Path"
    }
    # Returns the code of a program that starts a grandchild sharing its outputs and records the grandchild's process ID
    Function Get-ParentCode {
        Param ([String]$IdFile, [String]$After)
        '[Console]::Out.Write("before"); [Console]::Out.Flush(); $Info = New-Object Diagnostics.ProcessStartInfo("' + $script:Cmd + '", "/d /c ping -n 120 127.0.0.1"); $Info.UseShellExecute = $false; $Child = [Diagnostics.Process]::Start($Info); [IO.File]::WriteAllText("' + $IdFile + '", [String]$Child.Id); ' + $After
    }
    # Returns the code of a program that starts cmd.exe, which starts ping and ends, and then records ping's process ID; nothing links ping to the program any more
    Function Get-OrphanCode {
        Param ([String]$IdFile)
        '$Info = New-Object Diagnostics.ProcessStartInfo("' + $script:Cmd + '", "/d /c start """" /b ping -n 120 127.0.0.1"); $Info.UseShellExecute = $false; $Middle = [Diagnostics.Process]::Start($Info); $Middle.WaitForExit(); $Orphan = Get-CimInstance -ClassName Win32_Process -Filter ("Name=''PING.EXE'' AND ParentProcessId=" + $Middle.Id); [IO.File]::WriteAllText("' + $IdFile + '", [String]$Orphan.ProcessId); Start-Sleep -Seconds 100'
    }
    # Runs the function in a second runspace on a script text, waits for the process ID the program records, stops the runspace as Ctrl+C does, and returns whether that process has gone
    Function Test-ShellStop {
        Param ([String]$IdFile, [String]$Code)
        $Encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Code))
        $Shell = [PowerShell]::Create()
        Try {
            $null = $Shell.AddScript('param($Module, $Program, $Arguments) Import-Module -Name $Module; Invoke-OZOCapturedProcess -FilePath $Program -Arguments $Arguments').AddArgument($script:OZOModule.Path).AddArgument($script:PowerShell).AddArgument("-NoProfile -NonInteractive -EncodedCommand " + $Encoded)
            $null = $Shell.BeginInvoke()
            $Id = [Int32](Wait-Text -Path $IdFile)
            # Prove that it was running, or the test shows nothing
            Get-Process -Id $Id -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
            $Shell.Stop()
            Wait-Gone -Id $Id
        } Finally { $Shell.Dispose() }
    }
}

Describe "Invoke-OZOCapturedProcess" {
    Context "Results" {
        It "returns exit code <Code> without throwing" -ForEach @(@{ Code = 0 }, @{ Code = 1 }, @{ Code = 128 }, @{ Code = -1 }) {
            $Result = @(Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments ("/d /c exit " + $Code))
            $Result.Count | Should -Be 1
            $Result[0].ExitCode | Should -BeOfType [Int32]
            $Result[0].ExitCode | Should -Be $Code
            $Result[0].TimedOut | Should -BeExactly $false
            $Result[0].StandardOutput | Should -BeExactly ""
            $Result[0].StandardError | Should -BeExactly ""
        }
        It "has exactly the documented properties" {
            $Result = Invoke-OZOCapturedProcess $script:Cmd "/d /c exit 0"
            @($Result.PSObject.Properties.Name) | Should -Be @("ExitCode", "StandardOutput", "StandardError", "TimedOut")
        }
        It "keeps standard output and standard error apart" {
            $Result = Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c (echo one)&(echo two 1>&2)&exit 3"
            $Result.StandardOutput | Should -BeExactly "one`r`n"
            $Result.StandardError.Trim() | Should -BeExactly "two"
            $Result.ExitCode | Should -Be 3
        }
        It "reads more than a pipe holds from both outputs at once" {
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 60 } -Code '$Line = "x" * 1000; For ($i = 0; $i -lt 300; $i++) { [Console]::Out.Write($Line); [Console]::Error.Write($Line) }; exit 4'
            $Result.TimedOut | Should -BeFalse
            $Result.ExitCode | Should -Be 4
            $Result.StandardOutput | Should -BeExactly ("x" * 300000)
            $Result.StandardError | Should -BeLike ("*" + ("x" * 1000) + "*")
            $Result.StandardError.Length | Should -BeGreaterOrEqual 300000
        }
        It "reads both outputs as UTF-8" {
            $Expected = "caf" + [Char]0xE9 + [Char]0x20AC + [Char]::ConvertFromUtf32(0x1F600)
            $Bytes = ([Text.Encoding]::UTF8.GetBytes($Expected) | ForEach-Object { [String]$_ }) -join ","
            $Result = Invoke-Captured -Code ('$b = [Byte[]]@(' + $Bytes + '); $o = [Console]::OpenStandardOutput(); $o.Write($b,0,$b.Length); $o.Flush(); $e = [Console]::OpenStandardError(); $e.Write($b,0,$b.Length); $e.Flush()')
            $Result.StandardOutput | Should -BeExactly $Expected
            $Result.StandardError | Should -BeLike ("*" + $Expected + "*")
        }
        It "throws when the program doesn't exist" {
            $Failure = { Invoke-OZOCapturedProcess -FilePath (Join-Path -Path $TestDrive -ChildPath "missing.exe") } | Should -Throw -PassThru
            $Failure.Exception.InnerException | Should -BeOfType [System.ComponentModel.Win32Exception]
        }
        It "doesn't share this console with the program" {
            $Type = '[DllImport("kernel32.dll")] public static extern uint GetConsoleProcessList(uint[] l, uint n);'
            $Here = Add-Type -Namespace OZOTest -Name ConsoleHere -MemberDefinition $Type -PassThru
            $List = New-Object -TypeName "System.UInt32[]" -ArgumentList 64
            # Determine if there is no console here to share
            If ($Here::GetConsoleProcessList($List, 64) -eq 0) {
                Set-ItResult -Skipped -Because "this process has no console to share"
                return
            }
            $Result = Invoke-Captured -Code ('$c = Add-Type -Namespace OZOTest -Name ConsoleChild -MemberDefinition ''' + $Type + ''' -PassThru; $l = New-Object UInt32[] 64; $null = $c::GetConsoleProcessList($l, 64); [Console]::Out.Write($l -contains ' + $PID + ')')
            $Result.StandardOutput | Should -BeExactly "False"
        }
    }
    Context "Standard input" {
        BeforeAll {
            # Runs the function in a child of this edition, which has a console of its own, after the setup code. Returns the number of bytes the program read from its standard input, whether the input encoding is the same object as before, and whether the console's input code page is unchanged
            Function Invoke-InputTest {
                Param ([String]$Setup, [String]$Program = $script:PowerShell)
                $Count = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes('$s = [Console]::OpenStandardInput(); $n = 0; While ($s.ReadByte() -ne -1) { $n++ }; [Console]::Out.Write($n)'))
                (Invoke-Captured -Splat @{ TimeoutSeconds = 90 } -Code (@(
                            '$Native = Add-Type -Namespace OZOTest -Name InputTest -PassThru -MemberDefinition ''[DllImport("kernel32.dll")] public static extern bool FreeConsole(); [DllImport("kernel32.dll")] public static extern uint GetConsoleCP();'''
                            ('Import-Module -Name "' + $script:OZOModulePath + '"')
                            $Setup
                            '$Encoding = [Console]::InputEncoding; $CodePage = $Native::GetConsoleCP()'
                            ('Try { $Text = (Invoke-OZOCapturedProcess -FilePath "' + $Program + '" -Arguments "-NoProfile -NonInteractive -EncodedCommand ' + $Count + '").StandardOutput } Catch { $Text = $_.Exception.InnerException.GetType().Name }')
                            '[Console]::Out.Write($Text + "|" + [Object]::ReferenceEquals($Encoding, [Console]::InputEncoding) + "|" + ($CodePage -eq $Native::GetConsoleCP()))'
                        ) -join "`n")).StandardOutput
            }
        }
        It "is empty and ended, and leaves the console as it was, with <Name>" -ForEach @(
            @{ Name = "the console's own input encoding"; Setup = '' }
            @{ Name = "a UTF-8 console"; Setup = '[Console]::InputEncoding = [Text.Encoding]::UTF8' }
            @{ Name = "a UTF-16 console"; Setup = '[Console]::InputEncoding = [Text.Encoding]::Unicode' }
            @{ Name = "no console"; Setup = '$null = $Native::FreeConsole()' }
            @{ Name = "no console but a UTF-8 encoding"; Setup = '[Console]::InputEncoding = [Text.Encoding]::UTF8; $null = $Native::FreeConsole()' }
        ) {
            # Counting the bytes also catches a byte order mark, which .NET Framework writes when the input encoding has one
            Invoke-InputTest -Setup $Setup | Should -BeExactly "0|True|True"
        }
        It "leaves the console as it was when the program can't be started" {
            Invoke-InputTest -Setup '[Console]::InputEncoding = [Text.Encoding]::UTF8' -Program (Join-Path -Path $TestDrive -ChildPath "missing.exe") | Should -BeExactly "Win32Exception|True|True"
        }
    }
    Context "Environment" {
        It "sets, empties and removes variables for the program only" {
            $env:OZO_TEST_REMOVE = "parent"
            $env:OZO_TEST_KEEP = "parent"
            $env:OZO_TEST_EMPTY = "parent"
            Try {
                $Result = Invoke-Captured -Splat @{ Environment = @{ OZO_TEST_SET = "a b=c"; OZO_TEST_REMOVE = $null; OZO_TEST_EMPTY = "" } } -Code '$v = [Environment]::GetEnvironmentVariables(); [Console]::Out.Write([String]$v["OZO_TEST_SET"] + "|" + $v.Contains("OZO_TEST_REMOVE") + "|" + $v["OZO_TEST_KEEP"] + "|" + $v.Contains("OZO_TEST_EMPTY") + "|[" + $v["OZO_TEST_EMPTY"] + "]")'
                $Result.StandardOutput | Should -BeExactly "a b=c|False|parent|True|[]"
                $env:OZO_TEST_REMOVE | Should -BeExactly "parent"
                $env:OZO_TEST_EMPTY | Should -BeExactly "parent"
                $env:OZO_TEST_SET | Should -BeNullOrEmpty
            } Finally {
                Remove-Item -Path "Env:\OZO_TEST_REMOVE", "Env:\OZO_TEST_KEEP", "Env:\OZO_TEST_EMPTY" -ErrorAction SilentlyContinue
            }
        }
        It "refuses the variable name '<Name>'" -ForEach @(@{ Name = "" }, @{ Name = "A=B" }) {
            { Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -Environment @{ $Name = "x" } } | Should -Throw -ExceptionType ([System.ArgumentException])
        }
        It "refuses a variable name with a NUL" {
            { Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -Environment @{ "A$([Char]0)B" = "x" } } | Should -Throw -ExceptionType ([System.ArgumentException]) -ExpectedMessage "Not a valid environment variable name*"
        }
    }
    Context "Working folder" {
        It "starts the program in a folder relative to the PowerShell location" {
            $null = New-Item -Path (Join-Path -Path $TestDrive -ChildPath "work folder") -ItemType Directory -Force
            Push-Location -LiteralPath $TestDrive
            Try {
                (Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c cd" -WorkingDirectory ".\work folder").StandardOutput.Trim() | Should -BeLike "*\work folder"
            } Finally { Pop-Location }
        }
        It "refuses a working folder that isn't one" {
            { Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -WorkingDirectory "HKLM:\SOFTWARE" } | Should -Throw -ExceptionType ([System.ArgumentException])
        }
    }
    Context "Stopping" {
        It "stops the program and its grandchild at the time limit, and keeps the output so far" {
            $IdFile = Join-Path -Path $TestDrive -ChildPath "timeout.txt"
            $Clock = [Diagnostics.Stopwatch]::StartNew()
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 20 } -Code (Get-ParentCode -IdFile $IdFile -After 'Start-Sleep -Seconds 100')
            $Clock.Elapsed.TotalSeconds | Should -BeGreaterOrEqual 20
            $Clock.Elapsed.TotalSeconds | Should -BeLessThan 60
            $Result.TimedOut | Should -BeExactly $true
            $Result.ExitCode | Should -BeNullOrEmpty
            $Result.StandardOutput | Should -BeLike "*before*"
            Wait-Gone -Id ([Int32](Wait-Text -Path $IdFile)) | Should -BeTrue
        }
        It "doesn't stop a program that finishes within the limit" {
            $Result = Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c exit 6" -TimeoutSeconds 60
            $Result.TimedOut | Should -BeFalse
            $Result.ExitCode | Should -Be 6
        }
        It "returns when the program has ended although a grandchild still holds its outputs" {
            $IdFile = Join-Path -Path $TestDrive -ChildPath "holder.txt"
            $Clock = [Diagnostics.Stopwatch]::StartNew()
            $Result = Invoke-Captured -Code (Get-ParentCode -IdFile $IdFile -After '[Environment]::Exit(9)')
            $Id = [Int32](Wait-Text -Path $IdFile)
            Try {
                $Clock.Elapsed.TotalSeconds | Should -BeLessThan 45
                $Result.ExitCode | Should -Be 9
                $Result.TimedOut | Should -BeFalse
                $Result.StandardOutput | Should -BeLike "*before*"
                # Prove that the grandchild really was still running, or the test shows nothing
                Get-Process -Id $Id -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
            } Finally {
                $null = & (Join-Path -Path ([Environment]::GetFolderPath("System")) -ChildPath "taskkill.exe") /T /F /PID $Id
            }
        }
        It "stops the program and its grandchild when PowerShell is stopped, as Ctrl+C does" {
            $IdFile = Join-Path -Path $TestDrive -ChildPath "stop.txt"
            Test-ShellStop -IdFile $IdFile -Code (Get-ParentCode -IdFile $IdFile -After 'Start-Sleep -Seconds 100') | Should -BeTrue
        }
        It "stops a program whose parent has already ended at the time limit" {
            $IdFile = Join-Path -Path $TestDrive -ChildPath "orphan-timeout.txt"
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 25 } -Code (Get-OrphanCode -IdFile $IdFile)
            $Result.TimedOut | Should -BeExactly $true
            Wait-Gone -Id ([Int32](Wait-Text -Path $IdFile)) | Should -BeTrue
        }
        It "stops a program whose parent has already ended when PowerShell is stopped, as Ctrl+C does" {
            $IdFile = Join-Path -Path $TestDrive -ChildPath "orphan-stop.txt"
            Test-ShellStop -IdFile $IdFile -Code (Get-OrphanCode -IdFile $IdFile) | Should -BeTrue
        }
        It "refuses a program's request to start another outside the job object" {
            # CREATE_BREAKAWAY_FROM_JOB is 0x01000000; the same call without it is the control. The byte arrays are STARTUPINFO, which starts with its size, and PROCESS_INFORMATION
            $Code = '$Native = Add-Type -Namespace OZOTest -Name Breakaway -PassThru -MemberDefinition ''[DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern bool CreateProcessW(string a, System.Text.StringBuilder c, System.IntPtr p, System.IntPtr t, bool i, uint f, System.IntPtr e, string d, byte[] s, byte[] r);''; $Size = If ([IntPtr]::Size -eq 8) { 104 } Else { 68 }; ForEach ($Flag in 0, 0x01000000) { $Start = New-Object Byte[] $Size; $Start[0] = $Size; [Console]::Out.Write([String]$Native::CreateProcessW("' + $script:Cmd + '", [Text.StringBuilder]"cmd /d /c exit", [IntPtr]::Zero, [IntPtr]::Zero, $false, $Flag, [IntPtr]::Zero, [NullString]::Value, $Start, (New-Object Byte[] 24)) + "|") }'
            (Invoke-Captured -Splat @{ TimeoutSeconds = 60 } -Code $Code).StandardOutput | Should -BeExactly "True|False|"
        }
        It "stops a program that never stops writing, and keeps the text of both outputs" {
            $Clock = [Diagnostics.Stopwatch]::StartNew()
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 15 } -Code '[Console]::Out.Write("OUT"); [Console]::Error.Write("ERR"); $Watch = [Diagnostics.Stopwatch]::StartNew(); While ($Watch.Elapsed.TotalSeconds -lt 70) { [Console]::Out.Write("o" * 1000); [Console]::Error.Write("e" * 1000) }'
            $Clock.Elapsed.TotalSeconds | Should -BeLessThan 50
            $Result.TimedOut | Should -BeExactly $true
            $Result.StandardOutput.Contains("OUToooo") | Should -BeTrue
            $Result.StandardError.Contains("ERReeee") | Should -BeTrue
        }
        It "stops a program that closed its outputs and kept running" {
            $Code = 'Add-Type -Namespace OZOTest -Name Handle -MemberDefinition ''[DllImport("kernel32.dll")] public static extern System.IntPtr GetStdHandle(int n); [DllImport("kernel32.dll")] public static extern bool CloseHandle(System.IntPtr h);''; [Console]::Out.Write("early"); ForEach ($n in -11, -12) { $null = [OZOTest.Handle]::CloseHandle([OZOTest.Handle]::GetStdHandle($n)) }; Start-Sleep -Seconds 70'
            $Clock = [Diagnostics.Stopwatch]::StartNew()
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 20 } -Code $Code
            $Clock.Elapsed.TotalSeconds | Should -BeLessThan 50
            $Result.TimedOut | Should -BeExactly $true
            $Result.StandardOutput | Should -BeExactly "early"
        }
        It "refuses a negative time limit and has no limit by default" {
            { Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -TimeoutSeconds -1 } | Should -Throw -ErrorId "ParameterArgumentValidationError,Invoke-OZOCapturedProcess"
            $Parameter = (Get-Command -Name Invoke-OZOCapturedProcess).ScriptBlock.Ast.Body.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq "TimeoutSeconds" }
            $Parameter.DefaultValue.Value | Should -BeExactly 0
        }
        It "keeps standard error so far when a grandchild still holds the outputs" {
            $Code = '[Console]::Error.Write("problem"); $Info = New-Object Diagnostics.ProcessStartInfo("' + $script:Cmd + '", "/d /c ping -n 20 127.0.0.1"); $Info.UseShellExecute = $false; $null = [Diagnostics.Process]::Start($Info); [Environment]::Exit(9)'
            $Clock = [Diagnostics.Stopwatch]::StartNew()
            $Result = Invoke-Captured -Code $Code
            $Clock.Elapsed.TotalSeconds | Should -BeLessThan 18
            $Result.ExitCode | Should -Be 9
            $Result.StandardError.Contains("problem") | Should -BeTrue
        }
        It "waits for the last output of a grandchild that ends soon after the program" {
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 60 } -Code ('$Info = New-Object Diagnostics.ProcessStartInfo("' + $script:Cmd + '", "/d /c ping -n 4 127.0.0.1 >nul & echo late"); $Info.UseShellExecute = $false; $null = [Diagnostics.Process]::Start($Info); [Environment]::Exit(9)')
            $Result.ExitCode | Should -Be 9
            $Result.StandardOutput | Should -BeExactly "late`r`n"
        }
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
        It "starts the program anyway, and counts the wait against the time limit, when another runspace never releases the input encoding (Windows PowerShell)" {
            # Determine if this isn't Windows PowerShell
            If ($PSVersionTable.PSEdition -ne "Desktop") {
                Set-ItResult -Skipped -Because "only Windows PowerShell replaces the input encoding"
                return
            }
            $Shell = [PowerShell]::Create()
            $Locked = $false
            Try {
                # ping runs for about seven seconds after the function's ten-second wait for the lock, so it ends after 17 s; a limit of 13 s stops it only if the wait counts
                $null = $Shell.AddScript('param($Module, $Program) Import-Module -Name $Module; "ready"; Invoke-OZOCapturedProcess -FilePath $Program -Arguments "/d /c ping -n 8 127.0.0.1 >nul & exit 5" -TimeoutSeconds 13 -Verbose').AddArgument($script:OZOModulePath).AddArgument($script:Cmd)
                $Output = New-Object -TypeName "System.Management.Automation.PSDataCollection[PSObject]"
                [System.Threading.Monitor]::Enter([System.Console], [Ref]$Locked)
                $Clock = [Diagnostics.Stopwatch]::StartNew()
                $Handle = $Shell.BeginInvoke((New-Object -TypeName "System.Management.Automation.PSDataCollection[PSObject]"), $Output)
                $Handle.AsyncWaitHandle.WaitOne(60000) | Should -BeTrue
                # The wait for the lock is limited to ten seconds, so the call ends at the time limit, well before 25 s
                $Clock.Elapsed.TotalSeconds | Should -BeLessThan 25
                $Output.Count | Should -Be 2
                $Output[1].TimedOut | Should -BeExactly $true
                @($Shell.Streams.Verbose | Where-Object { $_.Message -like "*byte order mark*" }).Count | Should -Be 1
            } Finally {
                If ($Locked -eq $true) { [System.Threading.Monitor]::Exit([System.Console]) }
                $Shell.Dispose()
            }
        }
        It "starts the program without replacing the input encoding when another runspace never releases it (Windows PowerShell)" {
            # Determine if this isn't Windows PowerShell
            If ($PSVersionTable.PSEdition -ne "Desktop") {
                Set-ItResult -Skipped -Because "only Windows PowerShell replaces the input encoding"
                return
            }
            $Field = [System.Console].GetField("_inputEncoding", [System.Reflection.BindingFlags]"NonPublic,Static")
            $Original = $Field.GetValue($null)
            $Encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes('$s = [Console]::OpenStandardInput(); $b = New-Object Byte[] 16; $n = $s.Read($b, 0, 16); If ($n -eq 0) { "empty" } Else { ($b[0..($n - 1)] -join ",") }'))
            $Shell = [PowerShell]::Create()
            $Locked = $false
            Try {
                [System.Threading.Monitor]::Enter([System.Console], [Ref]$Locked)
                # An input encoding with a byte order mark, which the function would replace if it had the lock
                $Field.SetValue($null, [Text.UTF8Encoding]::new($true))
                $null = $Shell.AddScript('param($Module, $Program, $Arguments) Import-Module -Name $Module; Invoke-OZOCapturedProcess -FilePath $Program -Arguments $Arguments').AddArgument($script:OZOModulePath).AddArgument($script:PowerShell).AddArgument("-NoProfile -NonInteractive -EncodedCommand " + $Encoded)
                $Handle = $Shell.BeginInvoke()
                $Handle.AsyncWaitHandle.WaitOne(60000) | Should -BeTrue
                $Result = @($Shell.EndInvoke($Handle))
                $Result[0].StandardOutput.Trim() | Should -BeExactly "239,187,191"
                $Field.GetValue($null).GetPreamble().Length | Should -Be 3
            } Finally {
                $Field.SetValue($null, $Original)
                If ($Locked -eq $true) { [System.Threading.Monitor]::Exit([System.Console]) }
                $Shell.Dispose()
            }
        }
    }
    Context "Job object" {
        It "still stops the program and its grandchild when <Name>" -ForEach @(
            @{ Name = "there is no job object"; Refused = $false }
            @{ Name = "Windows refuses to put the program in it"; Refused = $true }
        ) {
            $script:FakeJob = $null
            # Determine if the assignment should be refused
            If ($Refused -eq $true) {
                # Assignment should be refused; give it a handle that isn't a job object's
                $script:FakeJob = InModuleScope -ModuleName OZO -ScriptBlock { New-OZOProcessJob }
                $script:FakeJob.Handle.Dispose()
                $script:FakeJob.Handle = [Microsoft.Win32.SafeHandles.SafeWaitHandle](New-Object -TypeName System.Threading.EventWaitHandle -ArgumentList $false, ([System.Threading.EventResetMode]::ManualReset)).SafeWaitHandle
            }
            Mock -CommandName New-OZOProcessJob -ModuleName OZO -MockWith { $script:FakeJob }
            $IdFile = Join-Path -Path $TestDrive -ChildPath ("fallback-" + $Refused + ".txt")
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 20 } -Code (Get-ParentCode -IdFile $IdFile -After 'Start-Sleep -Seconds 100')
            $Result.TimedOut | Should -BeExactly $true
            Wait-Gone -Id ([Int32](Wait-Text -Path $IdFile)) | Should -BeTrue
            Should -Invoke -CommandName New-OZOProcessJob -ModuleName OZO -Times 1 -Exactly
            # Determine if there was a handle to release
            If ($Refused -eq $true) { $script:FakeJob.Handle.IsClosed | Should -BeTrue }
        }
        It "releases its handle when the program <Name>" -ForEach @(@{ Name = "ends"; Missing = $false }, @{ Name = "can't be started"; Missing = $true }) {
            $script:FakeJob = InModuleScope -ModuleName OZO -ScriptBlock { New-OZOProcessJob }
            $script:FakeJob.Handle.IsClosed | Should -BeFalse
            Mock -CommandName New-OZOProcessJob -ModuleName OZO -MockWith { $script:FakeJob }
            # Determine if the program should be missing
            If ($Missing -eq $true) {
                { Invoke-OZOCapturedProcess -FilePath (Join-Path -Path $TestDrive -ChildPath "missing.exe") } | Should -Throw
            } Else {
                (Invoke-OZOCapturedProcess -FilePath $script:Cmd -Arguments "/d /c exit 0").ExitCode | Should -Be 0
            }
            $script:FakeJob.Handle.IsClosed | Should -BeTrue
        }
        It "gives nothing instead of failing when the Windows functions can't be called" {
            InModuleScope -ModuleName OZO -ScriptBlock {
                $Saved = $script:OZOProcessJobType
                Try {
                    # A type without the functions
                    $script:OZOProcessJobType = [String]
                    New-OZOProcessJob | Should -BeNullOrEmpty
                } Finally { $script:OZOProcessJobType = $Saved }
            }
        }
        It "works again after a second import in the same session" {
            $Shell = [PowerShell]::Create()
            Try {
                $Results = $Shell.AddScript('param($Path) ForEach ($Pass in 1, 2) { $Module = Import-Module -Name $Path -Force -PassThru; $Job = & $Module { New-OZOProcessJob }; $null -ne $Job; $Job.Handle.Dispose() }').AddArgument($script:OZOModulePath).Invoke()
                $Shell.HadErrors | Should -BeFalse
                @($Results) | Should -Be @($true, $true)
            } Finally { $Shell.Dispose() }
        }
    }
}
