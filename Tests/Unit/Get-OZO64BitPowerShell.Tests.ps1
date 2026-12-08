BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
}

Describe "Get-OZO64BitPowerShell" {
    It "returns a single Boolean" {
        $Result = @(Get-OZO64BitPowerShell)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Boolean]
    }
    It "returns True exactly when pointers are 8 bytes wide" {
        # An oracle independent of the code under test, which reads Environment.Is64BitProcess
        Get-OZO64BitPowerShell | Should -Be ([IntPtr]::Size -eq 8)
    }
    It "ignores stray arguments, as a function without CmdletBinding does" {
        { Get-OZO64BitPowerShell -eq $true } | Should -Not -Throw
    }
}
