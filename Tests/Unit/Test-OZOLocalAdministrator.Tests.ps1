BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
}

Describe "Test-OZOLocalAdministrator" {
    It "returns a single Boolean" {
        $Result = @(Test-OZOLocalAdministrator)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Boolean]
    }
    It "returns True exactly when the Administrators group is enabled in the current token (elevation, not membership)" {
        # An oracle independent of WindowsPrincipal.IsInRole: whoami lists the token's groups with their attributes. In a
        # non-elevated session under UAC, Administrators is present but 'Group used for deny only', so the function returns False.
        # Call Windows' whoami by full path; started from Git Bash, a bare whoami.exe finds Git's own copy first
        $Groups = @(& "$env:SystemRoot\System32\whoami.exe" /groups /fo csv | ConvertFrom-Csv)
        # Fail rather than pass silently when whoami failed or printed nothing: every token holds Everyone (S-1-1-0)
        $LASTEXITCODE | Should -Be 0
        @($Groups | Where-Object { $_.SID -eq "S-1-1-0" }).Count | Should -Be 1
        $Row = @($Groups | Where-Object { $_.SID -eq "S-1-5-32-544" })
        # Determine if whoami's attribute text is in a language this test can read
        If ($Row.Count -eq 1 -and $Row[0].Attributes -notmatch "Enabled group|Group used for deny only") {
            Set-ItResult -Skipped -Because "whoami's group attributes aren't in English on this computer"
            return
        }
        $Expected = ($Row.Count -eq 1 -and $Row[0].Attributes -match "Enabled group")
        Test-OZOLocalAdministrator | Should -Be $Expected
    }
    It "ignores stray arguments, so the call 'Test-OZOLocalAdministrator -eq `$true' in OZO-Publish-PowerShell keeps working" {
        # Without CmdletBinding, '-eq' and '$true' are passed to the function as arguments and ignored; the If statement then tests the output
        { Test-OZOLocalAdministrator -eq $true } | Should -Not -Throw
        Test-OZOLocalAdministrator -eq $true | Should -Be (Test-OZOLocalAdministrator)
        Test-OZOLocalAdministrator -eq $false | Should -Be (Test-OZOLocalAdministrator)
    }
}
