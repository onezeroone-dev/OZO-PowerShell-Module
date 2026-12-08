BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
}

Describe "Get-OZOHostname" {
    Context "with an FQDN" {
        It "returns <Expected> for '<FQDN>'" -ForEach @(
            @{ FQDN = "example.contoso.com"; Expected = "example" }
            @{ FQDN = "example"; Expected = "example" }
            @{ FQDN = "example."; Expected = "example" }
            @{ FQDN = "Mixed-Case.Contoso.COM"; Expected = "Mixed-Case" }
        ) {
            $Result = @(Get-OZOHostname -FQDN $FQDN)
            $Result.Count | Should -Be 1
            $Result[0] | Should -BeOfType [String]
            $Result[0] | Should -BeExactly $Expected
        }
        It "takes the FQDN by position" {
            Get-OZOHostname "alpha.contoso.com" | Should -BeExactly "alpha"
        }
        It "returns one host name per FQDN from the pipeline, in order" {
            @("alpha.contoso.com", "beta.contoso.com", "gamma" | Get-OZOHostname) | Should -Be @("alpha", "beta", "gamma")
        }
        It "returns an empty string for a name that starts with a dot (current behaviour)" {
            Get-OZOHostname -FQDN ".contoso.com" | Should -BeExactly ""
        }
        It "returns the first octet of an IPv4 address (current behaviour)" {
            Get-OZOHostname -FQDN "10.1.2.3" | Should -BeExactly "10"
        }
    }
    Context "without an FQDN" {
        BeforeAll {
            # Replace the computer name for these tests, and restore it afterwards
            $script:SavedComputerName = $env:COMPUTERNAME
            $env:COMPUTERNAME = "OZO-TEST-HOST"
        }
        AfterAll {
            $env:COMPUTERNAME = $script:SavedComputerName
        }
        It "returns the COMPUTERNAME environment variable when called without arguments" {
            Get-OZOHostname | Should -BeExactly "OZO-TEST-HOST"
        }
        It "returns the computer name for an empty string" {
            Get-OZOHostname -FQDN "" | Should -BeExactly "OZO-TEST-HOST"
        }
        It "returns the computer name for each empty or null pipeline item" {
            @("alpha.contoso.com", "", $null | Get-OZOHostname) | Should -Be @("alpha", "OZO-TEST-HOST", "OZO-TEST-HOST")
        }
    }
}
