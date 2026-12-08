BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
}

Describe "Get-OZONumberIsOdd" {
    It "returns <Expected> for <Number>" -ForEach @(
        @{ Number = 5; Expected = $true }
        @{ Number = 4; Expected = $false }
        @{ Number = 0; Expected = $false }
        @{ Number = 1; Expected = $true }
        @{ Number = -3; Expected = $true }
        @{ Number = -4; Expected = $false }
        @{ Number = [Int32]::MaxValue; Expected = $true }
        @{ Number = [Int32]::MinValue; Expected = $false }
    ) {
        $Result = @(Get-OZONumberIsOdd -Number $Number)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Boolean]
        $Result[0] | Should -Be $Expected
    }
    It "returns one result per number from the pipeline, in order" {
        @(5, 4, 3 | Get-OZONumberIsOdd) | Should -Be @($true, $false, $true)
    }
    It "takes the number by position" {
        Get-OZONumberIsOdd 7 | Should -BeTrue
    }
    It "accepts a numeric string" {
        Get-OZONumberIsOdd -Number "9" | Should -BeTrue
    }
    It "rounds a fraction to the nearest even integer before testing (current behaviour: 3.5 is not odd)" {
        Get-OZONumberIsOdd -Number 3.5 | Should -BeFalse
        Get-OZONumberIsOdd -Number 2.5 | Should -BeFalse
    }
    It "rejects a number outside the Int32 range" {
        { Get-OZONumberIsOdd -Number 3000000000 } | Should -Throw
    }
    It "rejects text that isn't a number" {
        { Get-OZONumberIsOdd -Number "seven" } | Should -Throw
    }
}
