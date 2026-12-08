BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
}

Describe "Get-OZO8601Date" {
    BeforeEach {
        # Fix the clock at an afternoon time with single-digit fields, to check 24-hour time and zero padding
        Mock -CommandName Get-Date -ModuleName OZO -MockWith { [DateTime]::new(2025, 2, 5, 17, 4, 3) }
    }
    It "returns <Expected> for <Arguments>" -ForEach @(
        @{ Arguments = "no switches"; Splat = @{}; Expected = "20250205" }
        @{ Arguments = "-Pretty"; Splat = @{ Pretty = $true }; Expected = "2025-02-05" }
        @{ Arguments = "-Time"; Splat = @{ Time = $true }; Expected = "20250205170403" }
        @{ Arguments = "-Pretty -Time"; Splat = @{ Pretty = $true; Time = $true }; Expected = "2025-02-05 17:04:03" }
    ) {
        $Result = @(Get-OZO8601Date @Splat)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [String]
        $Result[0] | Should -BeExactly $Expected
    }
    It "treats explicit false switches as absent" {
        Get-OZO8601Date -Pretty:$false -Time:$false | Should -BeExactly "20250205"
    }
    It "reads the clock once" {
        $null = Get-OZO8601Date -Pretty -Time
        Should -Invoke -CommandName Get-Date -ModuleName OZO -Times 1 -Exactly
    }
    It "uses midnight as 00, not 24 or 12" {
        Mock -CommandName Get-Date -ModuleName OZO -MockWith { [DateTime]::new(2025, 12, 31, 0, 0, 0) }
        Get-OZO8601Date -Pretty -Time | Should -BeExactly "2025-12-31 00:00:00"
    }
    It "returns the Gregorian date and colon time separators in the <Culture> culture" -Tag "M3" -ForEach @(
        @{ Culture = "th-TH" }
        @{ Culture = "fi-FI" }
        @{ Culture = "ar-SA" }
    ) {
        # Set the thread's culture for this test only
        $Original = [System.Threading.Thread]::CurrentThread.CurrentCulture
        Try {
            [System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::new($Culture)
            Get-OZO8601Date -Pretty -Time | Should -BeExactly "2025-02-05 17:04:03"
            Get-OZO8601Date -Time | Should -BeExactly "20250205170403"
        } Finally {
            [System.Threading.Thread]::CurrentThread.CurrentCulture = $Original
        }
    }
}
