BeforeAll {
    # Load the module under test and the child-session helper
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
    # The command each child session runs, and a script file that runs the same
    $script:ChildCommand = "Import-Module -Name '" + $script:OZOModulePath + "' -Force; Get-OZOUserInteractive"
    $script:ChildScript = Join-Path -Path $TestDrive -ChildPath "child.ps1"
    Set-Content -LiteralPath $script:ChildScript -Value $script:ChildCommand
}

Describe "Get-OZOUserInteractive" {
    It "returns a single Boolean" {
        $Result = @(Get-OZOUserInteractive)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Boolean]
    }
    It "ignores stray arguments, as a function without CmdletBinding does" {
        { Get-OZOUserInteractive -eq $true } | Should -Not -Throw
    }
    It "returns False when the process isn't user-interactive, without reading the command line" {
        # Determine if this process is user-interactive; Environment.UserInteractive can't be mocked
        If ([System.Environment]::UserInteractive -eq $true) {
            Set-ItResult -Skipped -Because "the test process is user-interactive, so this path can only be reached from a service or a scheduled task"
            return
        }
        Get-OZOUserInteractive | Should -BeFalse
    }
    Context "in child sessions started with different parameters" {
        BeforeEach {
            # Determine if this process is user-interactive; the child sessions inherit it, and every case below assumes it
            If ([System.Environment]::UserInteractive -eq $false) {
                Set-ItResult -Skipped -Because "the test process isn't user-interactive, so every child session returns False"
            }
        }
        It "returns <Expected> for <Case>" -ForEach @(
            @{ Case = "no host parameters"; Arguments = @("-NoProfile", "-Command"); Expected = "True" }
            @{ Case = "-NonInteractive"; Arguments = @("-NoProfile", "-NonInteractive", "-Command"); Expected = "False" }
            @{ Case = "-noni"; Arguments = @("-NoProfile", "-noni", "-Command"); Expected = "False" }
            @{ Case = "/NonInteractive"; Arguments = @("-NoProfile", "/NonInteractive", "-Command"); Expected = "False" }
            @{ Case = "-NONINTERACTIVE"; Arguments = @("-NoProfile", "-NONINTERACTIVE", "-Command"); Expected = "False" }
            @{ Case = "-NonInteractive after -ExecutionPolicy Bypass placed first"; Arguments = @("-NonInteractive", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command"); Expected = "False" }
        ) {
            Invoke-OZOChildSession -ArgumentList ($Arguments + $script:ChildCommand) | Should -BeExactly $Expected
        }
        It "ignores -NonInteractive passed to the script after -File" {
            Invoke-OZOChildSession -ArgumentList @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $script:ChildScript, "-NonInteractive") | Should -BeExactly "True"
        }
        It "ignores -NonInteractive inside the -Command text" {
            Invoke-OZOChildSession -ArgumentList @("-NoProfile", "-Command", ($script:ChildCommand + " # -NonInteractive")) | Should -BeExactly "True"
        }
        It "returns False for -NonInteractive after a host parameter that takes a value: <Case>" -Tag "M1" -ForEach @(
            @{ Case = "-ExecutionPolicy Bypass"; Arguments = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-NonInteractive", "-Command") }
            @{ Case = "-InputFormat Text"; Arguments = @("-NoProfile", "-InputFormat", "Text", "-NonInteractive", "-Command") }
            @{ Case = "-ExecutionPolicy Bypass, then -File"; Arguments = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-NonInteractive", "-File") }
            @{ Case = "-ep Bypass"; Arguments = @("-NoProfile", "-ep", "Bypass", "-NonInteractive", "-Command") }
            @{ Case = "-WorkingDirectory"; Arguments = @("-NoProfile", "-WorkingDirectory", $env:SystemRoot, "-NonInteractive", "-Command") }
        ) {
            # Determine if the case ends with -File, which takes the script path rather than the command text
            If ($Arguments[-1] -eq "-File") {
                $Arguments = $Arguments + $script:ChildScript
            } Else {
                $Arguments = $Arguments + $script:ChildCommand
            }
            Invoke-OZOChildSession -ArgumentList $Arguments | Should -BeExactly "False"
        }
    }
}

Describe "Test-OZOHostNonInteractive (private)" -Tag "M1" {
    It "is not exported" {
        Get-Command -Name Test-OZOHostNonInteractive -Module OZO -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
    It "returns <Expected> for: <Line>" -ForEach @(
        @{ Line = "(no arguments)"; Expected = $false }
        @{ Line = "-NoProfile -Command x"; Expected = $false }
        @{ Line = "-NonInteractive"; Expected = $true }
        @{ Line = "-noni -Command x"; Expected = $true }
        @{ Line = "-nonint -Command x"; Expected = $true }
        @{ Line = "/NonInteractive -Command x"; Expected = $true }
        @{ Line = "--NonInteractive -Command x"; Expected = $true }
        @{ Line = "-NONINTERACTIVE"; Expected = $true }
        @{ Line = "-non -Command x"; Expected = $false }
        @{ Line = "-ExecutionPolicy Bypass -NonInteractive -File s.ps1"; Expected = $true }
        @{ Line = "-ep Bypass -noni -File s.ps1"; Expected = $true }
        @{ Line = "-ex Bypass -noni -File s.ps1"; Expected = $true }
        @{ Line = "-executionp Bypass -noni -File s.ps1"; Expected = $true }
        @{ Line = "-WindowStyle Hidden -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-w Hidden -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-InputFormat Text -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-inp Text -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-if Text -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-OutputFormat Text -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-o Text -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-of Text -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-ConfigurationName Admins -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-config Admins -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-ConfigurationFile c.pssc -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-CustomPipeName p -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-SettingsFile s.json -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-settings s.json -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-WorkingDirectory C:\ -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-wd C:\ -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-wo C:\ -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-Version 5.1 -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-PSConsoleFile c.psc1 -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-ea e30= -NonInteractive -Command x"; Expected = $true }
        @{ Line = "-File s.ps1 -NonInteractive"; Expected = $false }
        @{ Line = "-f s.ps1 -NonInteractive"; Expected = $false }
        @{ Line = "-ExecutionPolicy Bypass -File s.ps1 -NonInteractive"; Expected = $false }
        @{ Line = "-Command x -NonInteractive"; Expected = $false }
        @{ Line = "-c x -NonInteractive"; Expected = $false }
        @{ Line = "-EncodedCommand e30= -NonInteractive"; Expected = $false }
        @{ Line = "-e e30= -NonInteractive"; Expected = $false }
        @{ Line = "-ec e30= -NonInteractive"; Expected = $false }
        @{ Line = "-CommandWithArgs x -NonInteractive"; Expected = $false }
        @{ Line = "-cwa x -NonInteractive"; Expected = $false }
        @{ Line = "s.ps1 -NonInteractive"; Expected = $false }
        @{ Line = "-ep:Bypass -NonInteractive -Command x"; Expected = $false }
        @{ Line = "-NoProfile -NoLogo -STA -NonInteractive"; Expected = $true }
        @{ Line = "- -NonInteractive"; Expected = $true }
    ) {
        # Split the line on spaces; "(no arguments)" stands for an empty list
        [String[]]$Arguments = @()
        If ($Line -ne "(no arguments)") { $Arguments = $Line -split " " }
        $Result = @(& $script:OZOModule { param($List) Test-OZOHostNonInteractive -ArgumentList $List } $Arguments)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Boolean]
        $Result[0] | Should -Be $Expected
    }
}
