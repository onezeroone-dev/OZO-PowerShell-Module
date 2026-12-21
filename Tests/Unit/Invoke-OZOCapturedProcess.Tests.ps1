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
            { Invoke-OZOCapturedProcess -FilePath (Join-Path -Path $TestDrive -ChildPath "missing.exe") } | Should -Throw
        }
    }
    Context "Standard input" {
        It "gives the program an empty, ended standard input" {
            # Counting the bytes also catches a byte order mark
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 60 } -Code '$s = [Console]::OpenStandardInput(); $n = 0; While ($s.ReadByte() -ne -1) { $n++ }; [Console]::Out.Write($n)'
            $Result.TimedOut | Should -BeFalse
            $Result.StandardOutput | Should -BeExactly "0"
        }
    }
    Context "Environment" {
        It "sets, empties and removes variables for the program only" {
            $env:OZO_TEST_REMOVE = "parent"
            $env:OZO_TEST_KEEP = "parent"
            $env:OZO_TEST_EMPTY = "parent"
            Try {
                $Result = Invoke-Captured -Splat @{ Environment = @{ OZO_TEST_SET = "a b=c"; OZO_TEST_REMOVE = $null; OZO_TEST_EMPTY = "" } } -Code '$v = [Environment]::GetEnvironmentVariables(); [Console]::Out.Write([String]$v["OZO_TEST_SET"] + "|" + $v.Contains("OZO_TEST_REMOVE") + "|" + $v["OZO_TEST_KEEP"] + "|[" + $v["OZO_TEST_EMPTY"] + "]")'
                $Result.StandardOutput | Should -BeExactly "a b=c|False|parent|[]"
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
            $Result = Invoke-Captured -Splat @{ TimeoutSeconds = 8 } -Code (Get-ParentCode -IdFile $IdFile -After 'Start-Sleep -Seconds 100')
            $Clock.Elapsed.TotalSeconds | Should -BeGreaterOrEqual 8
            $Clock.Elapsed.TotalSeconds | Should -BeLessThan 45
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
            $Encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes((Get-ParentCode -IdFile $IdFile -After 'Start-Sleep -Seconds 100')))
            $Shell = [PowerShell]::Create()
            Try {
                $null = $Shell.AddScript('param($Module, $Program, $Arguments) Import-Module -Name $Module; Invoke-OZOCapturedProcess -FilePath $Program -Arguments $Arguments').AddArgument($script:OZOModule.Path).AddArgument($script:PowerShell).AddArgument("-NoProfile -NonInteractive -EncodedCommand " + $Encoded)
                $null = $Shell.BeginInvoke()
                $Id = [Int32](Wait-Text -Path $IdFile)
                Get-Process -Id $Id -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
                $Shell.Stop()
                Wait-Gone -Id $Id | Should -BeTrue
            } Finally { $Shell.Dispose() }
        }
    }
}
