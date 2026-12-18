BeforeAll {
    # Load the module under test and the child-process helpers
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOChildProcess.ps1")
}

Describe "ConvertTo-OZOQuotedArgument" {
    It "quotes <Case>" -ForEach @(
        @{ Case = "a plain word"; Value = 'plain'; Expected = '"plain"' }
        @{ Case = "an empty string"; Value = ''; Expected = '""' }
        @{ Case = "spaces"; Value = 'a b  c'; Expected = '"a b  c"' }
        @{ Case = "a double quote"; Value = 'say "hi"'; Expected = '"say \"hi\""' }
        @{ Case = "a lone double quote"; Value = '"'; Expected = '"\""' }
        @{ Case = "two double quotes together"; Value = 'a""b'; Expected = '"a\"\"b"' }
        @{ Case = "a backslash before a double quote"; Value = 'a\"b'; Expected = '"a\\\"b"' }
        @{ Case = "two backslashes before a double quote"; Value = 'a\\"b'; Expected = '"a\\\\\"b"' }
        @{ Case = "a trailing backslash"; Value = 'C:\x\'; Expected = '"C:\x\\"' }
        @{ Case = "two trailing backslashes"; Value = 'C:\x\\'; Expected = '"C:\x\\\\"' }
        @{ Case = "a lone backslash"; Value = '\'; Expected = '"\\"' }
        @{ Case = "backslashes in the middle, left alone"; Value = 'C:\Program Files\x'; Expected = '"C:\Program Files\x"' }
        @{ Case = "a UNC path"; Value = '\\server\share\'; Expected = '"\\server\share\\"' }
        @{ Case = "a backslash before a final newline, left alone (L1: only backslashes at the true end are doubled)"; Value = ('x\' + "`n"); Expected = ('"x\' + "`n" + '"') }
        @{ Case = "a backslash before a final carriage return and newline, left alone"; Value = ('x\' + "`r`n"); Expected = ('"x\' + "`r`n" + '"') }
        @{ Case = "PowerShell and cmd.exe characters, left alone"; Value = '$env:PATH & | < > ^ % ;'; Expected = '"$env:PATH & | < > ^ % ;"' }
    ) {
        ConvertTo-OZOQuotedArgument -Value $Value | Should -BeExactly $Expected
    }
    It "returns one string for each piped argument" {
        $Result = @('a', 'b c', '' | ConvertTo-OZOQuotedArgument)
        $Result.Count | Should -Be 3
        $Result | Should -BeExactly @('"a"', '"b c"', '""')
    }
    It "takes the value by position" {
        ConvertTo-OZOQuotedArgument 'x y' | Should -BeExactly '"x y"'
    }
    It "refuses a NUL character, which can't be passed on a command line" {
        { ConvertTo-OZOQuotedArgument -Value ("a" + [Char]0 + "b") } | Should -Throw
    }
    It "quotes `$null as an empty string" {
        # A null string binds as an empty string in PowerShell, so it is quoted rather than refused
        ConvertTo-OZOQuotedArgument -Value $null | Should -BeExactly '""'
    }
    Context "round trip through a real child process" {
        BeforeAll {
            $script:EchoOutput = Join-Path -Path $TestDrive -ChildPath "argv.txt"
            $script:EchoScript = Write-OZOArgvEchoScript -Folder $TestDrive -OutputPath $script:EchoOutput
            $script:Executable = (Get-Process -Id $PID).Path
            # Arguments that are hard to quote; the non-ASCII one is built from a code so this file stays ASCII
            $script:Hard = @(
                '', 'plain', 'a b', 'say "hi"', '"', 'a""b', 'a\"b', 'a\\"b', 'C:\x\', 'C:\x\\', '\', '\\server\share\',
                ' leading and trailing ', "tab`there", '-NonInteractive', '-File', '$env:PATH', '& | < > ^ %', ("caf" + [Char]0x00E9), '""', '\\"\\', ('x\' + "`n"), ('x\' + "`r`n")
            )
        }
        BeforeEach {
            Remove-Item -LiteralPath $script:EchoOutput -Force -ErrorAction SilentlyContinue
        }
        It "brings every argument back unchanged, through the child's own command-line parsing" {
            $CommandLine = "-NoProfile -ExecutionPolicy Bypass -File " + (ConvertTo-OZOQuotedArgument -Value $script:EchoScript) + " OZO-ARGV-MARKER " + (($script:Hard | ConvertTo-OZOQuotedArgument) -join " ")
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments $CommandLine -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.ExitCode | Should -Be 0 -Because $Child.Error
            $Received = Read-OZOArgvEcho -OutputPath $script:EchoOutput
            $Received.Count | Should -Be $script:Hard.Count
            For ($Index = 0; $Index -lt $script:Hard.Count; $Index++) {
                $Received[$Index] | Should -BeExactly $script:Hard[$Index] -Because ("argument " + $Index + " should survive")
            }
        }
        It "brings a single empty argument back as one empty argument" {
            $CommandLine = "-NoProfile -ExecutionPolicy Bypass -File " + (ConvertTo-OZOQuotedArgument -Value $script:EchoScript) + " OZO-ARGV-MARKER " + (ConvertTo-OZOQuotedArgument -Value '')
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments $CommandLine -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.ExitCode | Should -Be 0 -Because $Child.Error
            $Received = Read-OZOArgvEcho -OutputPath $script:EchoOutput
            $Received.Count | Should -Be 1
            $Received[0] | Should -BeExactly ''
        }
        It "is needed: without escaping, a trailing backslash swallows the closing quote (control)" {
            # Naive quoting of C:\x\ followed by another argument; the child sees one merged argument
            $CommandLine = "-NoProfile -ExecutionPolicy Bypass -File " + (ConvertTo-OZOQuotedArgument -Value $script:EchoScript) + ' OZO-ARGV-MARKER "C:\x\" next'
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments $CommandLine -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.ExitCode | Should -Be 0 -Because $Child.Error
            $Received = Read-OZOArgvEcho -OutputPath $script:EchoOutput
            $Received.Count | Should -Be 1
            $Received[0] | Should -BeExactly 'C:\x" next'
        }
    }
}
