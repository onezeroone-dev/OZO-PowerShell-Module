BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # The documented character sets, written independently of the module (single quotes, so nothing is expanded)
    $script:Alphanumerics = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
    $script:Specials = '!@#$%^&*()-_=+[]{};:,.?/'
}

Describe "New-OZOSecurePassword" {
    Context "with the real random-number generator" {
        It "returns a single String of <Length> characters with exactly <SpecialsCount> specials" -ForEach @(
            @{ Length = 2; SpecialsCount = 2 }
            @{ Length = 2; SpecialsCount = 0 }
            @{ Length = 16; SpecialsCount = 2 }
            @{ Length = 32; SpecialsCount = 0 }
            @{ Length = 64; SpecialsCount = 16 }
            @{ Length = 64; SpecialsCount = 64 }
        ) {
            $Result = @(New-OZOSecurePassword -CharacterCount $Length -SpecialsCount $SpecialsCount)
            $Result.Count | Should -Be 1
            $Result[0] | Should -BeOfType [String]
            $Result[0].Length | Should -Be $Length
            @($Result[0].ToCharArray() | Where-Object { $script:Specials.IndexOf($_) -ge 0 }).Count | Should -Be $SpecialsCount
            @($Result[0].ToCharArray() | Where-Object { $script:Alphanumerics.IndexOf($_) -ge 0 }).Count | Should -Be ($Length - $SpecialsCount)
        }
        It "defaults to 16 characters with 2 specials" {
            $Password = New-OZOSecurePassword
            $Password.Length | Should -Be 16
            @($Password.ToCharArray() | Where-Object { $script:Specials.IndexOf($_) -ge 0 }).Count | Should -Be 2
        }
        It "takes the character and special counts by position" {
            $Password = New-OZOSecurePassword 20 5
            $Password.Length | Should -Be 20
            @($Password.ToCharArray() | Where-Object { $script:Specials.IndexOf($_) -ge 0 }).Count | Should -Be 5
        }
        It "uses every documented special character and nothing else" {
            # 2400 specials over 24 characters: the chance of missing any one is about 24 * (23/24)^2400, effectively zero
            $Password = New-OZOSecurePassword -CharacterCount 2400 -SpecialsCount 2400
            $Used = @($Password.ToCharArray() | Sort-Object -Unique -CaseSensitive)
            $Used | Should -Be @($script:Specials.ToCharArray() | Sort-Object -Unique -CaseSensitive)
        }
        It "uses every documented alphanumeric character and nothing else" {
            $Password = New-OZOSecurePassword -CharacterCount 6200 -SpecialsCount 0
            $Used = @($Password.ToCharArray() | Sort-Object -Unique -CaseSensitive)
            $Used | Should -Be @($script:Alphanumerics.ToCharArray() | Sort-Object -Unique -CaseSensitive)
        }
        It "shuffles the specials rather than leaving them at the end" {
            # With 2 specials in 16 characters, both land in the last two places 1 time in 120; 50 passwords all doing so is impossible in practice
            $Shuffled = @(1..50 | ForEach-Object { New-OZOSecurePassword } | Where-Object { $_.Substring(0, 14).IndexOfAny($script:Specials.ToCharArray()) -ge 0 })
            $Shuffled.Count | Should -BeGreaterThan 0
        }
        It "returns a different password each time" {
            @(1..100 | ForEach-Object { New-OZOSecurePassword } | Sort-Object -Unique -CaseSensitive).Count | Should -Be 100
        }
    }
    Context "with a fixed random index" {
        BeforeEach {
            # Always pick index 0: 'A' for alphanumerics, '!' for specials, and swap each position with the first while shuffling
            Mock -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -MockWith { 0 }
        }
        It "fills alphanumerics, then specials, then shuffles, drawing 2n-1 indexes in all" {
            New-OZOSecurePassword -CharacterCount 4 -SpecialsCount 1 | Should -BeExactly "AA!A"
            Should -Invoke -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -Times 7 -Exactly
            Should -Invoke -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -Times 3 -Exactly -ParameterFilter { $UpperBound -eq 62 }
            Should -Invoke -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -Times 1 -Exactly -ParameterFilter { $UpperBound -eq 24 }
        }
        It "shuffles with the Fisher-Yates bounds n, n-1, ... 2" {
            $null = New-OZOSecurePassword -CharacterCount 5 -SpecialsCount 0
            ForEach ($Bound in 5, 4, 3, 2) {
                Should -Invoke -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -Times 1 -Exactly -ParameterFilter { $UpperBound -eq $Bound }
            }
        }
    }
    Context "with -RequireEachClass" {
        It "always includes an uppercase letter, a lowercase letter and a digit, with <Length> characters and <SpecialsCount> specials" -ForEach @(
            @{ Length = 3; SpecialsCount = 0 }
            @{ Length = 5; SpecialsCount = 2 }
            @{ Length = 16; SpecialsCount = 0 }
            @{ Length = 16; SpecialsCount = 2 }
        ) {
            # 200 passwords: without the switch, a 3-character password lacks a class about 83% of the time
            ForEach ($Attempt in 1..200) {
                $Password = New-OZOSecurePassword -CharacterCount $Length -SpecialsCount $SpecialsCount -RequireEachClass
                $Password.Length | Should -Be $Length
                $Password | Should -MatchExactly '[A-Z]'
                $Password | Should -MatchExactly '[a-z]'
                $Password | Should -MatchExactly '[0-9]'
                @($Password.ToCharArray() | Where-Object { $script:Specials.IndexOf($_) -ge 0 }).Count | Should -Be $SpecialsCount
            }
        }
        It "generates again, with the same draws per attempt, until every class is present" {
            # Index sequence: the first attempt draws only 'A' (index 0); the second draws 'a', '0', 'A' in turn before shuffling with index 0
            $script:Draws = [System.Collections.Generic.Queue[Int32]]::new()
            ForEach ($Value in @(0, 0, 0, 0, 0, 26, 52, 0, 0, 0)) { $script:Draws.Enqueue($Value) }
            Mock -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -MockWith { $script:Draws.Dequeue() }
            $Password = New-OZOSecurePassword -CharacterCount 3 -SpecialsCount 0 -RequireEachClass
            # The shuffle with index 0 rotates "a0A" to "0Aa"
            $Password | Should -BeExactly "0Aa"
            # 3 fills and 2 shuffle draws per attempt, two attempts
            Should -Invoke -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -Times 10 -Exactly
        }
        It "gives up with an InvalidOperationException after 1000 failed attempts" {
            Mock -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -MockWith { 0 }
            { New-OZOSecurePassword -CharacterCount 3 -SpecialsCount 0 -RequireEachClass } | Should -Throw -ExceptionType ([System.InvalidOperationException])
        }
        It "rejects fewer than three non-special characters" {
            { New-OZOSecurePassword -CharacterCount 4 -SpecialsCount 2 -RequireEachClass } | Should -Throw -ExceptionType ([System.ArgumentOutOfRangeException])
        }
        It "doesn't change the draws without the switch" {
            Mock -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -MockWith { 0 }
            New-OZOSecurePassword -CharacterCount 4 -SpecialsCount 1 | Should -BeExactly "AA!A"
            Should -Invoke -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -Times 7 -Exactly
        }
    }
    Context "with -AsSecureString" {
        It "returns a single read-only SecureString of the requested length" {
            $Result = @(New-OZOSecurePassword -CharacterCount 20 -SpecialsCount 4 -AsSecureString)
            $Result.Count | Should -Be 1
            $Result[0] | Should -BeOfType [System.Security.SecureString]
            $Result[0].Length | Should -Be 20
            $Result[0].IsReadOnly() | Should -BeTrue
        }
        It "holds the same password the plain-text form would" {
            Mock -CommandName Get-OZOSecureRandomIndex -ModuleName OZO -MockWith { 0 }
            $Secure = New-OZOSecurePassword -CharacterCount 4 -SpecialsCount 1 -AsSecureString
            [PSCredential]::new("x", $Secure).GetNetworkCredential().Password | Should -BeExactly "AA!A"
        }
        It "works with -RequireEachClass" {
            $Plain = [PSCredential]::new("x", (New-OZOSecurePassword -CharacterCount 12 -SpecialsCount 2 -RequireEachClass -AsSecureString)).GetNetworkCredential().Password
            $Plain.Length | Should -Be 12
            $Plain | Should -MatchExactly '[A-Z]'
            $Plain | Should -MatchExactly '[a-z]'
            $Plain | Should -MatchExactly '[0-9]'
        }
    }
    Context "parameter validation" {
        It "rejects a character count of <CharacterCount>" -ForEach @(
            @{ CharacterCount = 1 }
            @{ CharacterCount = 0 }
            @{ CharacterCount = -5 }
            @{ CharacterCount = 32768 }
        ) {
            { New-OZOSecurePassword -CharacterCount $CharacterCount -SpecialsCount 0 } | Should -Throw
        }
        It "rejects a negative special count" {
            { New-OZOSecurePassword -SpecialsCount -1 } | Should -Throw
        }
        It "throws an ArgumentOutOfRangeException when the special count exceeds the character count" {
            { New-OZOSecurePassword -CharacterCount 4 -SpecialsCount 5 } | Should -Throw -ExceptionType ([System.ArgumentOutOfRangeException])
        }
        It "throws even when the caller asks to continue on errors, because it uses throw" {
            { New-OZOSecurePassword -CharacterCount 4 -SpecialsCount 5 -ErrorAction SilentlyContinue } | Should -Throw
        }
    }
}
