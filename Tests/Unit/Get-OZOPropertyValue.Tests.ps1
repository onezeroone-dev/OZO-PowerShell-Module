BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
}

Describe "Get-OZOPropertyValue" {
    BeforeAll {
        $script:Object = [PSCustomObject]@{ Name = "x"; Zero = 0; Empty = ""; Null = $null; One = @("only"); None = @(); Many = @(1, 2, 3); Flag = $false }
    }
    It "returns the value of an existing property: <Name>" -ForEach @(
        @{ Name = "Name"; Expected = "x" }
        @{ Name = "Zero"; Expected = 0 }
        @{ Name = "Empty"; Expected = "" }
        @{ Name = "Flag"; Expected = $false }
    ) {
        Get-OZOPropertyValue -InputObject $script:Object -Name $Name | Should -BeExactly $Expected
    }
    It "returns `$null for a property that holds `$null" {
        Get-OZOPropertyValue -InputObject $script:Object -Name "Null" | Should -BeNullOrEmpty
    }
    It "matches the name without regard to case" {
        Get-OZOPropertyValue -InputObject $script:Object -Name "NAME" | Should -BeExactly "x"
    }
    It "returns `$null for a missing property under Set-StrictMode -Version Latest" {
        Set-StrictMode -Version Latest
        Get-OZOPropertyValue -InputObject $script:Object -Name "Missing" | Should -BeNullOrEmpty
    }
    It "returns `$null for a `$null object" {
        Get-OZOPropertyValue -InputObject $null -Name "Name" | Should -BeNullOrEmpty
    }
    It "returns a collection whole, as a class method does: <Name>" -ForEach @(
        @{ Name = "One"; Count = 1 }
        @{ Name = "None"; Count = 0 }
        @{ Name = "Many"; Count = 3 }
    ) {
        $Value = Get-OZOPropertyValue -InputObject $script:Object -Name $Name
        # Determine the shape without unrolling: the variable must hold the array itself
        , $Value | Should -BeOfType [System.Object[]]
        $Value.Count | Should -Be $Count
    }
    It "reads properties of .NET objects and CIM-like objects" {
        Get-OZOPropertyValue -InputObject (Get-Item -LiteralPath $TestDrive) -Name "PSIsContainer" | Should -BeTrue
        Get-OZOPropertyValue -InputObject ([Version]"1.2.3") -Name "Minor" | Should -Be 2
    }
    It "reads a hashtable's own properties, not its keys" {
        $Table = @{ Key = "v" }
        Get-OZOPropertyValue -InputObject $Table -Name "Count" | Should -Be 1
        Get-OZOPropertyValue -InputObject $Table -Name "Key" | Should -BeNullOrEmpty
    }
    It "returns `$null, without an error, for a computed property whose getter throws (I4, as the help says)" {
        $Object = [PSCustomObject]@{ Name = "x" }
        $Object | Add-Member -MemberType ScriptProperty -Name "Broken" -Value { throw "getter failed" }
        $Errors = @(Get-OZOPropertyValue -InputObject $Object -Name "Broken" 2>&1)
        $Errors.Count | Should -Be 1
        $Errors[0] | Should -BeNullOrEmpty
    }
    It "refuses an empty name" {
        { Get-OZOPropertyValue -InputObject $script:Object -Name "" } | Should -Throw
    }
    It "can be called from a class method in a session that imported the module" {
        # A class defined at run time, as a script's class would be
        $Class = [ScriptBlock]::Create('class OZOTestReader { static [Object] Read([Object]$Entry, [String]$Key) { return Get-OZOPropertyValue -InputObject $Entry -Name $Key } }; [OZOTestReader]')
        $Type = & $Class
        $Type::Read($script:Object, "Name") | Should -BeExactly "x"
        $Type::Read($null, "Name") | Should -BeNullOrEmpty
        $Type::Read($script:Object, "Missing") | Should -BeNullOrEmpty
        @($Type::Read($script:Object, "Many")).Count | Should -Be 3
    }
}
