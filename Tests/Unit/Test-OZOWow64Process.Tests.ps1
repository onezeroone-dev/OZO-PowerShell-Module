BeforeAll {
    # Load the module under test and the child-process helpers
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOChildProcess.ps1")
}

Describe "Test-OZOWow64Process" {
    It "returns a single Boolean" {
        $Result = @(Test-OZOWow64Process)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Boolean]
    }
    It "returns True exactly when Windows is 64-bit and pointers in this process are 4 bytes wide" {
        # An oracle independent of Environment.Is64BitProcess, which the function reads
        Test-OZOWow64Process | Should -Be ([Environment]::Is64BitOperatingSystem -and [IntPtr]::Size -eq 4)
    }
    It "returns <Expected> in <Case> Windows PowerShell" -ForEach @(
        @{ Case = "32-bit (SysWOW64)"; Folder = "SysWOW64"; Expected = "True" }
        @{ Case = "64-bit (System32)"; Folder = "System32"; Expected = "False" }
    ) {
        $PowerShell = Join-Path -Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Windows)) -ChildPath ($Folder + "\WindowsPowerShell\v1.0\powershell.exe")
        # Determine if this edition of Windows PowerShell exists here; 32-bit Windows has no SysWOW64
        If (-not ([Environment]::Is64BitOperatingSystem -and (Test-Path -LiteralPath $PowerShell -PathType Leaf))) {
            Set-ItResult -Skipped -Because ("this machine has no " + $Case + " Windows PowerShell")
            return
        }
        $Command = "Import-Module -Name '" + $script:OZOModulePath + "' -Force; [Console]::Out.WriteLine([String](Test-OZOWow64Process))"
        $Child = Invoke-OZOTestChild -FilePath $PowerShell -Arguments ("-NoProfile -ExecutionPolicy Bypass -Command " + (ConvertTo-OZOQuotedArgument -Value $Command)) -RemovePSModulePath
        $Child.Output.Trim() | Should -BeExactly $Expected -Because $Child.Error
    }
    It "differs from Get-OZO64BitPowerShell only in meaning: in a 64-bit process both say so" {
        # Determine if this process is 64-bit; the test run normally is
        If ([IntPtr]::Size -ne 8) {
            Set-ItResult -Skipped -Because "the test process is 32-bit"
            return
        }
        Test-OZOWow64Process | Should -BeFalse
        Get-OZO64BitPowerShell | Should -BeTrue
    }
}
