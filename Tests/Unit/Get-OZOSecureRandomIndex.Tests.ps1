BeforeAll {
    # Load the module under test and the fake random-number generator
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
}

Describe "Get-OZOSecureRandomIndex" {
    Context "with a fake generator" {
        It "returns the value modulo the upper bound: <Value> with bound <UpperBound> gives <Expected>" -ForEach @(
            @{ Value = 7; UpperBound = 10; Expected = 7 }
            @{ Value = 17; UpperBound = 10; Expected = 7 }
            @{ Value = 0; UpperBound = 62; Expected = 0 }
            @{ Value = 123456789; UpperBound = 62; Expected = 123456789 % 62 }
            @{ Value = 4294967289; UpperBound = 10; Expected = 9 }
            @{ Value = 4294967295; UpperBound = 1; Expected = 0 }
            @{ Value = 4294967291; UpperBound = 32767; Expected = 4294967291 % 32767 }
        ) {
            $Generator = New-OZOFakeRandomNumberGenerator -Values @($Value)
            $Result = @(Get-OZOSecureRandomIndex -UpperBound $UpperBound -Generator $Generator)
            $Result.Count | Should -Be 1
            $Result[0] | Should -BeOfType [Int32]
            $Result[0] | Should -Be $Expected
            $Generator.Calls | Should -Be 1
        }
        It "rejects values at or above the largest multiple of the bound, to avoid modulo bias" {
            # For bound 10 the limit is 4294967290; 4294967295 and 4294967290 are rejected, 3 is accepted
            $Generator = New-OZOFakeRandomNumberGenerator -Values @(4294967295, 4294967290, 3)
            Get-OZOSecureRandomIndex -UpperBound 10 -Generator $Generator | Should -Be 3
            $Generator.Calls | Should -Be 3
        }
        It "never rejects a value when the bound divides 2^32" {
            $Generator = New-OZOFakeRandomNumberGenerator -Values @(4294967295)
            Get-OZOSecureRandomIndex -UpperBound 16 -Generator $Generator | Should -Be 15
            $Generator.Calls | Should -Be 1
        }
        It "takes the upper bound and generator by position" {
            $Generator = New-OZOFakeRandomNumberGenerator -Values @(5)
            Get-OZOSecureRandomIndex 4 $Generator | Should -Be 1
        }
        It "doesn't dispose of the caller's generator" {
            $Generator = New-OZOFakeRandomNumberGenerator -Values @(1, 2)
            $null = Get-OZOSecureRandomIndex -UpperBound 10 -Generator $Generator
            Get-OZOSecureRandomIndex -UpperBound 10 -Generator $Generator | Should -Be 2
        }
    }
    Context "with a real generator" {
        BeforeAll {
            $script:Generator = [System.Security.Cryptography.RandomNumberGenerator]::Create()
        }
        AfterAll {
            $script:Generator.Dispose()
        }
        It "spreads 8000 draws over 0 to 3 roughly evenly" {
            # Expected 2000 per bucket, standard deviation about 39; the 1700-2300 window is over 7 deviations wide each side
            $Counts = @(0, 0, 0, 0)
            For ($Index = 0; $Index -lt 8000; $Index++) {
                $Counts[(Get-OZOSecureRandomIndex -UpperBound 4 -Generator $script:Generator)]++
            }
            ForEach ($Count in $Counts) {
                $Count | Should -BeGreaterThan 1700
                $Count | Should -BeLessThan 2300
            }
        }
    }
    Context "parameter validation" {
        It "rejects the upper bound <UpperBound>" -ForEach @(
            @{ UpperBound = 0 }
            @{ UpperBound = -1 }
            @{ UpperBound = 32768 }
        ) {
            $Generator = New-OZOFakeRandomNumberGenerator -Values @(1)
            { Get-OZOSecureRandomIndex -UpperBound $UpperBound -Generator $Generator } | Should -Throw
            $Generator.Calls | Should -Be 0
        }
        It "rejects a null generator" {
            { Get-OZOSecureRandomIndex -UpperBound 10 -Generator $null } | Should -Throw
        }
        It "rejects an object that isn't a RandomNumberGenerator" {
            { Get-OZOSecureRandomIndex -UpperBound 10 -Generator "not a generator" } | Should -Throw
        }
    }
}
