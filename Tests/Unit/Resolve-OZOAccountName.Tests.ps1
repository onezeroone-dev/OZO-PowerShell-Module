BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # The names Windows gives well-known SIDs, in the language of this computer; translating them asks only this computer
    $script:Administrators = ([System.Security.Principal.SecurityIdentifier]::new("S-1-5-32-544")).Translate([System.Security.Principal.NTAccount]).Value
    $script:System = ([System.Security.Principal.SecurityIdentifier]::new("S-1-5-18")).Translate([System.Security.Principal.NTAccount]).Value
}

Describe "Resolve-OZOAccountName" {
    It "translates a SID to its account name" {
        Resolve-OZOAccountName -Sid "S-1-5-32-544" | Should -BeExactly $script:Administrators
        $script:Administrators | Should -Match '\\'
    }
    It "translates the current account's SID to DOMAIN\name" {
        $Identity = [System.Security.Principal.WindowsIdentity]::GetCurrent()
        Resolve-OZOAccountName -Sid $Identity.User.Value | Should -BeExactly $Identity.Name
    }
    It "returns the text it was given when <Case>, and says why in the verbose stream" -ForEach @(
        @{ Case = "no account has the SID"; Sid = "S-1-5-21-1-2-3-4999" }
        @{ Case = "the text isn't a SID"; Sid = "not-a-sid" }
        @{ Case = "the text is an account name"; Sid = "BUILTIN\Administrators" }
    ) {
        $Output = @(Resolve-OZOAccountName -Sid $Sid -Verbose 4>&1)
        @($Output | Where-Object { $_ -isnot [System.Management.Automation.VerboseRecord] }) | Should -Be @($Sid)
        (@($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }).Message -join "`n") | Should -BeLike ("Unable to translate '" + $Sid + "'*")
    }
    It "returns an empty string for <Case>" -ForEach @(
        @{ Case = "an empty string"; Sid = "" }
        @{ Case = "`$null"; Sid = $null }
    ) {
        Resolve-OZOAccountName -Sid $Sid | Should -BeExactly ""
    }
    It "never throws, even with -ErrorAction Stop" {
        { Resolve-OZOAccountName -Sid "S-1-5-21-1-2-3-4999" -ErrorAction Stop } | Should -Not -Throw
    }
    It "accepts SIDs from the pipeline, and returns one name for each, in order" {
        @("S-1-5-18", "not-a-sid", "S-1-5-32-544" | Resolve-OZOAccountName) | Should -Be @($script:System, "not-a-sid", $script:Administrators)
    }
}
