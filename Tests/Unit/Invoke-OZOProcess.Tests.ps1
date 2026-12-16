BeforeAll {
    # Load the module under test and the child-process helpers
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOChildProcess.ps1")
    # cmd.exe by full path, from the system rather than from PATH
    $script:Cmd = Join-Path -Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::System)) -ChildPath "cmd.exe"
}

Describe "Invoke-OZOProcess" {
    It "returns the program's exit code <Code> as a single Int32" -ForEach @(
        @{ Code = 0 }
        @{ Code = 1 }
        @{ Code = 7 }
        @{ Code = 3010 }
        @{ Code = -1 }
    ) {
        $Result = @(Invoke-OZOProcess -FilePath $script:Cmd -Arguments ("/d /c exit " + $Code))
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Int32]
        $Result[0] | Should -Be $Code
    }
    It "takes FilePath and Arguments by position, as the scripts' own copies did" {
        Invoke-OZOProcess $script:Cmd "/d /c exit 5" | Should -Be 5
    }
    It "runs a program without arguments when Arguments is left out" {
        # whoami.exe by full path (Git for Windows ships another) runs, prints one line and exits 0 without arguments
        $Whoami = Join-Path -Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::System)) -ChildPath "whoami.exe"
        Invoke-OZOProcess -FilePath $Whoami | Should -Be 0
    }
    It "passes the command line to the program unchanged" {
        $EchoOutput = Join-Path -Path $TestDrive -ChildPath "argv-process.txt"
        $EchoScript = Write-OZOArgvEchoScript -Folder $TestDrive -OutputPath $EchoOutput
        $Values = @('a b', 'say "hi"', 'C:\x\', '')
        # A child of the same edition; Invoke-OZOProcess passes PSModulePath on unchanged, which is right for the same edition
        $Executable = (Get-Process -Id $PID).Path
        $Code = Invoke-OZOProcess -FilePath $Executable -Arguments ("-NoProfile -ExecutionPolicy Bypass -File " + (ConvertTo-OZOQuotedArgument -Value $EchoScript) + " OZO-ARGV-MARKER " + (($Values | ConvertTo-OZOQuotedArgument) -join " "))
        $Code | Should -Be 0
        $Received = Read-OZOArgvEcho -OutputPath $EchoOutput
        $Received | Should -BeExactly $Values
    }
    It "lets the child inherit this process's environment" {
        $Output = Join-Path -Path $TestDrive -ChildPath "env.txt"
        $env:OZO_TEST_INHERIT = "inherited-value"
        Try {
            Invoke-OZOProcess -FilePath $script:Cmd -Arguments ('/d /c echo %OZO_TEST_INHERIT%>"' + $Output + '"') | Should -Be 0
        } Finally {
            Remove-Item -Path Env:\OZO_TEST_INHERIT -ErrorAction SilentlyContinue
        }
        (Get-Content -LiteralPath $Output -Raw).Trim() | Should -BeExactly "inherited-value"
    }
    It "throws when the program doesn't exist" {
        { Invoke-OZOProcess -FilePath (Join-Path -Path $TestDrive -ChildPath "missing.exe") -Arguments "x" } | Should -Throw
    }
    It "refuses an empty FilePath" {
        { Invoke-OZOProcess -FilePath "" -Arguments "x" } | Should -Throw
    }
    Context "WorkingDirectory" {
        BeforeAll {
            $script:WorkFolder = Join-Path -Path $TestDrive -ChildPath "work folder"
            $null = New-Item -Path $script:WorkFolder -ItemType Directory -Force
        }
        It "starts the program in the given folder" {
            Invoke-OZOProcess -FilePath $script:Cmd -Arguments "/d /c cd > cwd.txt" -WorkingDirectory $script:WorkFolder | Should -Be 0
            (Get-Content -LiteralPath (Join-Path -Path $script:WorkFolder -ChildPath "cwd.txt") -Raw).Trim() | Should -BeExactly ((Get-Item -LiteralPath $script:WorkFolder).FullName)
        }
        It "resolves a relative folder from the PowerShell location, not the process's working folder" {
            Push-Location -LiteralPath $TestDrive
            Try {
                Invoke-OZOProcess -FilePath $script:Cmd -Arguments "/d /c cd > cwd-relative.txt" -WorkingDirectory ".\work folder" | Should -Be 0
            } Finally {
                Pop-Location
            }
            (Get-Content -LiteralPath (Join-Path -Path $script:WorkFolder -ChildPath "cwd-relative.txt") -Raw).Trim() | Should -BeExactly ((Get-Item -LiteralPath $script:WorkFolder).FullName)
        }
        It "throws, without starting the program, when the folder doesn't exist" {
            $Marker = Join-Path -Path $TestDrive -ChildPath "started.txt"
            { Invoke-OZOProcess -FilePath $script:Cmd -Arguments ('/d /c echo x>"' + $Marker + '"') -WorkingDirectory (Join-Path -Path $TestDrive -ChildPath "missing") } | Should -Throw
            Test-Path -LiteralPath $Marker | Should -BeFalse
        }
        It "throws when the path is a file, not a folder" {
            $File = Join-Path -Path $TestDrive -ChildPath "a-file.txt"
            Set-Content -LiteralPath $File -Value "x"
            { Invoke-OZOProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -WorkingDirectory $File } | Should -Throw -ExceptionType ([System.ArgumentException])
        }
        It "throws when the path is not in the file system" {
            { Invoke-OZOProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -WorkingDirectory "HKLM:\SOFTWARE" } | Should -Throw -ExceptionType ([System.ArgumentException])
        }
        It "refuses an empty folder" {
            { Invoke-OZOProcess -FilePath $script:Cmd -Arguments "/d /c exit 0" -WorkingDirectory "" } | Should -Throw
        }
    }
}
