BeforeAll {
    # Load the module under test and the child-process helpers
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOChildProcess.ps1")
}

Describe "Test-OZOProcessScript" {
    It "returns <Expected> when <Case>" -ForEach @(
        @{ Case = "the script is the -File target"; Arguments = @("powershell.exe", "-NoProfile", "-File", "C:\S\my-script.ps1", "-Reboot"); Expected = $true }
        @{ Case = "the script is named without -File"; Arguments = @("powershell.exe", "C:\S\my-script.ps1"); Expected = $true }
        @{ Case = "the -File target has a relative path"; Arguments = @("pwsh.exe", "-File", ".\my-script.ps1"); Expected = $true }
        @{ Case = "the -File target uses forward slashes"; Arguments = @("pwsh.exe", "-File", "C:/S/my-script.ps1"); Expected = $true }
        @{ Case = "the -File target differs only in case"; Arguments = @("powershell.exe", "-File", "C:\S\MY-SCRIPT.PS1"); Expected = $true }
        @{ Case = "another script is the -File target"; Arguments = @("powershell.exe", "-File", "C:\S\caller.ps1", "C:\S\my-script.ps1"); Expected = $false }
        @{ Case = "the target only ends with the same name"; Arguments = @("powershell.exe", "-File", "C:\S\not-my-script.ps1"); Expected = $false }
        @{ Case = "the process was started with -NoExit"; Arguments = @("powershell.exe", "-NoExit", "-File", "C:\S\my-script.ps1"); Expected = $false }
        @{ Case = "the process was started with -noe"; Arguments = @("powershell.exe", "-noe", "-File", "C:\S\my-script.ps1"); Expected = $false }
        @{ Case = "the process was started with /NoExit"; Arguments = @("powershell.exe", "/NoExit", "-File", "C:\S\my-script.ps1"); Expected = $false }
        @{ Case = "the process was started with --noexit"; Arguments = @("pwsh.exe", "--noexit", "-File", "C:\S\my-script.ps1"); Expected = $false }
        @{ Case = "the process runs a command, not a file"; Arguments = @("powershell.exe", "-Command", "& 'C:\S\other.ps1'"); Expected = $false }
        @{ Case = "there are no arguments"; Arguments = @(); Expected = $false }
    ) {
        Test-OZOProcessScript -ScriptPath "C:\S\my-script.ps1" -CommandLineArgument $Arguments | Should -Be $Expected
    }
    It "treats a script argument that starts with -noe as -NoExit, as the scripts' own copies did" {
        # A known limitation, kept for identical behaviour: the check doesn't stop at the script path
        Test-OZOProcessScript -ScriptPath "C:\S\my-script.ps1" -CommandLineArgument @("powershell.exe", "-File", "C:\S\my-script.ps1", "-NoEmail") | Should -BeFalse
    }
    It "returns False for an empty script path, such as an interactive session's `$PSCommandPath" {
        Test-OZOProcessScript -ScriptPath "" -CommandLineArgument @("powershell.exe", "-File", "C:\S\my-script.ps1") | Should -BeFalse
    }
    It "returns a single Boolean" {
        $Result = @(Test-OZOProcessScript -ScriptPath "C:\S\my-script.ps1" -CommandLineArgument @("powershell.exe", "-File", "C:\S\my-script.ps1"))
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Boolean]
    }
    It "returns False in this test process by default, which wasn't started to run the given script" {
        Test-OZOProcessScript -ScriptPath "C:\S\my-script.ps1" | Should -BeFalse
    }
    Context "in a real child process" {
        BeforeAll {
            $script:Executable = (Get-Process -Id $PID).Path
            $script:Child = Join-Path -Path $TestDrive -ChildPath "process script.ps1"
            Set-Content -LiteralPath $script:Child -Encoding ASCII -Value @(
                ('Import-Module -Name ''' + $script:OZOModulePath + ''' -Force'),
                '[Console]::Out.WriteLine([String](Test-OZOProcessScript -ScriptPath $PSCommandPath))',
                'exit 0'
            )
        }
        It "returns True for the script's own -File run" {
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments ("-NoProfile -ExecutionPolicy Bypass -File " + (ConvertTo-OZOQuotedArgument -Value $script:Child)) -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.Output.Trim() | Should -BeExactly "True" -Because $Child.Error
        }
        It "returns False when the script is run from -Command" {
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments ("-NoProfile -ExecutionPolicy Bypass -Command " + (ConvertTo-OZOQuotedArgument -Value ("& '" + $script:Child + "'"))) -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.Output.Trim() | Should -BeExactly "False" -Because $Child.Error
        }
    }
}
