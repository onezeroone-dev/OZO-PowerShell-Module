# Parameters
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'The CIM mocks run inside the module; one global holds their processes and owners and is removed in AfterAll.')]
Param ()

BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # Windows' own File Explorer, in the case Windows reports it (C:\WINDOWS\Explorer.EXE), which differs from GetFolderPath's
    $script:Explorer = Join-Path -Path ([System.Environment]::GetFolderPath([System.Environment+SpecialFolder]::Windows).ToUpperInvariant()) -ChildPath "Explorer.EXE"
    $script:SessionId = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
    # New-OZOTestProcess function; builds a client-only Win32_Process instance, which the real Invoke-CimMethod parameter accepts
    Function New-OZOTestProcess {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Creates an object in memory; changes no system state.")]
        Param ([String]$Handle, [AllowNull()][String]$ExecutablePath)
        $Properties = @{ Name = "explorer.exe"; Handle = $Handle }
        If ($null -ne $ExecutablePath) { $Properties.ExecutablePath = $ExecutablePath }
        New-CimInstance -ClassName Win32_Process -Property $Properties -ClientOnly
    }
}

AfterAll {
    Remove-Variable -Name OZOTestCim -Scope Global -ErrorAction SilentlyContinue
}

Describe "Get-OZODesktopUserSid" {
    BeforeEach {
        # Processes to list, and each handle's owner as GetOwnerSid returns it
        $global:OZOTestCim = @{ Processes = @(); Owners = @{} }
        Mock -ModuleName OZO -CommandName Get-CimInstance -MockWith { $global:OZOTestCim.Processes }
        Mock -ModuleName OZO -CommandName Invoke-CimMethod -MockWith { $global:OZOTestCim.Owners[[String]$PesterBoundParameters.InputObject.Handle] }
    }
    It "returns the SID of the account that runs File Explorer" {
        $global:OZOTestCim.Processes = @(New-OZOTestProcess -Handle "1" -ExecutablePath $script:Explorer)
        $global:OZOTestCim.Owners["1"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-1001" }
        @(Get-OZODesktopUserSid) | Should -Be @("S-1-5-21-1-2-3-1001")
    }
    It "asks for this session's explorer.exe processes only" {
        $null = Get-OZODesktopUserSid
        Should -Invoke -ModuleName OZO -CommandName Get-CimInstance -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.ClassName -eq "Win32_Process" -and $PesterBoundParameters.Filter -eq ("Name='explorer.exe' AND SessionId=" + $script:SessionId) }
    }
    It "reads owners with WhatIf and Confirm turned off, so a -WhatIf run finds the same account" {
        $global:OZOTestCim.Processes = @(New-OZOTestProcess -Handle "1" -ExecutablePath $script:Explorer)
        $global:OZOTestCim.Owners["1"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-1001" }
        $null = Get-OZODesktopUserSid
        Should -Invoke -ModuleName OZO -CommandName Invoke-CimMethod -Times 1 -Exactly -ParameterFilter {
            $PesterBoundParameters.MethodName -eq "GetOwnerSid" -and $PesterBoundParameters.ContainsKey("WhatIf") -and $PesterBoundParameters.WhatIf -eq $false -and $PesterBoundParameters.ContainsKey("Confirm") -and $PesterBoundParameters.Confirm -eq $false
        }
    }
    It "returns each account once" {
        $global:OZOTestCim.Processes = @((New-OZOTestProcess -Handle "1" -ExecutablePath $script:Explorer), (New-OZOTestProcess -Handle "2" -ExecutablePath $script:Explorer))
        $global:OZOTestCim.Owners["1"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-1001" }
        $global:OZOTestCim.Owners["2"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-1001" }
        @(Get-OZODesktopUserSid) | Should -Be @("S-1-5-21-1-2-3-1001")
    }
    It "returns every account when File Explorer runs as several, so the caller can refuse to guess" {
        $global:OZOTestCim.Processes = @((New-OZOTestProcess -Handle "1" -ExecutablePath $script:Explorer), (New-OZOTestProcess -Handle "2" -ExecutablePath $script:Explorer))
        $global:OZOTestCim.Owners["1"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-1001" }
        $global:OZOTestCim.Owners["2"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-500" }
        @(Get-OZODesktopUserSid) | Should -Be @("S-1-5-21-1-2-3-1001", "S-1-5-21-1-2-3-500")
    }
    It "ignores an explorer.exe outside the Windows folder, without asking for its owner: <Case>" -ForEach @(
        @{ Case = "another folder"; Path = "C:\Temp\explorer.exe" }
        @{ Case = "no path (another account's process)"; Path = $null }
        @{ Case = "a lookalike name"; Path = "C:\WINDOWS\Explorer.EXE.bak" }
    ) {
        $global:OZOTestCim.Processes = @((New-OZOTestProcess -Handle "9" -ExecutablePath $Path), (New-OZOTestProcess -Handle "1" -ExecutablePath $script:Explorer))
        $global:OZOTestCim.Owners["9"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-6-6-6-1001" }
        $global:OZOTestCim.Owners["1"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-1001" }
        @(Get-OZODesktopUserSid) | Should -Be @("S-1-5-21-1-2-3-1001")
        Should -Invoke -ModuleName OZO -CommandName Invoke-CimMethod -Times 1 -Exactly
    }
    It "returns nothing, never a guess, when an owner <Case>" -ForEach @(
        @{ Case = "can't be read (ReturnValue 2)"; Owner = [PSCustomObject]@{ ReturnValue = 2; Sid = "" } }
        @{ Case = "has no ReturnValue"; Owner = [PSCustomObject]@{ Sid = "S-1-5-21-6-6-6-1001" } }
        @{ Case = "is `$null"; Owner = $null }
        @{ Case = "isn't a SID"; Owner = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1' OR Name LIKE '%" } }
        @{ Case = "ends in a line feed"; Owner = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-1001`n" } }
        @{ Case = "is empty"; Owner = [PSCustomObject]@{ ReturnValue = 0; Sid = "" } }
    ) {
        $global:OZOTestCim.Processes = @((New-OZOTestProcess -Handle "1" -ExecutablePath $script:Explorer), (New-OZOTestProcess -Handle "2" -ExecutablePath $script:Explorer))
        $global:OZOTestCim.Owners["1"] = [PSCustomObject]@{ ReturnValue = 0; Sid = "S-1-5-21-1-2-3-1001" }
        $global:OZOTestCim.Owners["2"] = $Owner
        @(Get-OZODesktopUserSid).Count | Should -Be 0
    }
    It "returns nothing when there is no File Explorer" {
        @(Get-OZODesktopUserSid).Count | Should -Be 0
    }
    It "returns nothing, and says why in the verbose stream, when <Case> fails" -ForEach @(
        @{ Case = "listing processes"; Command = "Get-CimInstance" }
        @{ Case = "reading an owner"; Command = "Invoke-CimMethod" }
    ) {
        $global:OZOTestCim.Processes = @(New-OZOTestProcess -Handle "1" -ExecutablePath $script:Explorer)
        Mock -ModuleName OZO -CommandName $Command -MockWith { throw "WMI is broken" }
        $Output = @(Get-OZODesktopUserSid -Verbose 4>&1)
        @($Output | Where-Object { $_ -isnot [System.Management.Automation.VerboseRecord] }).Count | Should -Be 0
        (@($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }).Message -join "`n") | Should -Match "WMI is broken"
    }
    It "throws on another operating system, before listing processes" {
        Mock -ModuleName OZO -CommandName Test-OZOWindowsPlatform -MockWith { $false }
        { Get-OZODesktopUserSid } | Should -Throw -ExceptionType ([System.PlatformNotSupportedException]) -ExpectedMessage "Get-OZODesktopUserSid runs only on Windows."
        Should -Invoke -ModuleName OZO -CommandName Get-CimInstance -Times 0 -Exactly
    }
}

Describe "Test-OZOSidFormat" {
    It "returns <Expected> for '<Text>'" -ForEach @(
        @{ Text = "S-1-5-18"; Expected = $true }
        @{ Text = "S-1-5-21-1004336348-1177238915-682003330-1001"; Expected = $true }
        @{ Text = "S-1-12-1-1-2-3-4"; Expected = $true }
        @{ Text = "S-1-"; Expected = $false }
        @{ Text = ""; Expected = $false }
        @{ Text = "S-1-5-18'"; Expected = $false }
        @{ Text = " S-1-5-18"; Expected = $false }
        @{ Text = "S-1-5-18 "; Expected = $false }
        @{ Text = "S-1-5-18`n"; Expected = $false }
        @{ Text = "S-1-5-18`r`nS-1-5-19"; Expected = $false }
    ) {
        & $script:OZOModule { Param ($Text) Test-OZOSidFormat -Sid $Text } $Text | Should -Be $Expected
    }
    It "returns False for `$null" {
        & $script:OZOModule { Test-OZOSidFormat -Sid $null } | Should -BeFalse
    }
}
