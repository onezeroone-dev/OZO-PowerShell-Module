BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # The keys and values the function reads
    $script:CbsKey = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending"
    $script:WuKey = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired"
    $script:ActiveKey = "HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName"
    $script:PendingKey = "HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName"
    $script:SessionKey = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager"
}

Describe "Get-OZOPendingReboot" {
    BeforeEach {
        # By default: no key, the agent reports no restart, and both computer names are the same; nothing on the computer is read
        Mock -ModuleName OZO -CommandName Test-OZORegistryKeyPresent -MockWith { $false }
        Mock -ModuleName OZO -CommandName Get-OZOUpdateAgentRebootRequired -MockWith { $false }
        Mock -ModuleName OZO -CommandName Get-OZORegistryValueData -MockWith { $null }
        Mock -ModuleName OZO -CommandName Get-OZORegistryValueData -ParameterFilter { $PesterBoundParameters.Path -like "*\ComputerName\*ComputerName" -and $PesterBoundParameters.Name -eq "ComputerName" } -MockWith { "LAB-PC" }
    }
    It "returns no signals when nothing is pending, as an empty String array" {
        $Result = Get-OZOPendingReboot
        $Result.RestartPending | Should -BeFalse
        , $Result.Signals | Should -BeOfType [String[]]
        $Result.Signals.Count | Should -Be 0
        $Result.PendingFileRename | Should -BeFalse
        @($Result.PSObject.Properties.Name) | Should -Be @("RestartPending", "Signals", "PendingFileRename")
    }
    It "reports Component Based Servicing when its RebootPending key exists" {
        Mock -ModuleName OZO -CommandName Test-OZORegistryKeyPresent -ParameterFilter { $PesterBoundParameters.Path -eq $script:CbsKey } -MockWith { $true }
        $Result = Get-OZOPendingReboot
        $Result.RestartPending | Should -BeTrue
        , $Result.Signals | Should -BeOfType [String[]]
        @($Result.Signals) | Should -Be @("Component Based Servicing")
    }
    It "reports Windows Update when the agent says a restart is required, without reading the key" {
        Mock -ModuleName OZO -CommandName Get-OZOUpdateAgentRebootRequired -MockWith { $true }
        @((Get-OZOPendingReboot).Signals) | Should -Be @("Windows Update")
        Should -Invoke -ModuleName OZO -CommandName Test-OZORegistryKeyPresent -ParameterFilter { $PesterBoundParameters.Path -eq $script:WuKey } -Times 0 -Exactly
    }
    It "trusts the agent over the key when the agent can be asked" {
        Mock -ModuleName OZO -CommandName Test-OZORegistryKeyPresent -ParameterFilter { $PesterBoundParameters.Path -eq $script:WuKey } -MockWith { $true }
        (Get-OZOPendingReboot).RestartPending | Should -BeFalse
    }
    It "falls back to the Windows Update key when the agent can't be asked, and says why in the verbose stream" {
        Mock -ModuleName OZO -CommandName Get-OZOUpdateAgentRebootRequired -MockWith { throw "agent unavailable" }
        Mock -ModuleName OZO -CommandName Test-OZORegistryKeyPresent -ParameterFilter { $PesterBoundParameters.Path -eq $script:WuKey } -MockWith { $true }
        $Output = @(Get-OZOPendingReboot -Verbose 4>&1)
        $Verbose = @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] })
        $Result = @($Output | Where-Object { $_ -isnot [System.Management.Automation.VerboseRecord] })
        $Result.Count | Should -Be 1
        @($Result[0].Signals) | Should -Be @("Windows Update")
        ($Verbose.Message -join "`n") | Should -Match "Unable to ask the Windows Update Agent.*agent unavailable"
    }
    It "reports nothing for Windows Update when the agent can't be asked and the key is absent" {
        Mock -ModuleName OZO -CommandName Get-OZOUpdateAgentRebootRequired -MockWith { throw "agent unavailable" }
        (Get-OZOPendingReboot).RestartPending | Should -BeFalse
        Should -Invoke -ModuleName OZO -CommandName Test-OZORegistryKeyPresent -ParameterFilter { $PesterBoundParameters.Path -eq $script:WuKey } -Times 1 -Exactly
    }
    It "reports a computer rename when the pending name differs from the active name" {
        Mock -ModuleName OZO -CommandName Get-OZORegistryValueData -ParameterFilter { $PesterBoundParameters.Path -eq $script:PendingKey } -MockWith { "NEW-PC" }
        @((Get-OZOPendingReboot).Signals) | Should -Be @("Computer rename")
    }
    It "reports no rename when <Case>" -ForEach @(
        @{ Case = "the names differ only in case"; Pending = "lab-pc" }
        @{ Case = "the pending name is empty"; Pending = "" }
        @{ Case = "the pending name is missing"; Pending = $null }
    ) {
        $script:PendingValue = $Pending
        Mock -ModuleName OZO -CommandName Get-OZORegistryValueData -ParameterFilter { $PesterBoundParameters.Path -eq $script:PendingKey } -MockWith { $script:PendingValue }
        (Get-OZOPendingReboot).RestartPending | Should -BeFalse
    }
    It "reports pending file renames without counting them as a signal" {
        Mock -ModuleName OZO -CommandName Get-OZORegistryValueData -ParameterFilter { $PesterBoundParameters.Path -eq $script:SessionKey -and $PesterBoundParameters.Name -eq "PendingFileRenameOperations" } -MockWith { [String[]]@("\??\C:\old.dll", "") }
        $Result = Get-OZOPendingReboot
        $Result.PendingFileRename | Should -BeTrue
        $Result.RestartPending | Should -BeFalse
    }
    It "treats a pending file rename value holding only empty strings as none" {
        Mock -ModuleName OZO -CommandName Get-OZORegistryValueData -ParameterFilter { $PesterBoundParameters.Name -eq "PendingFileRenameOperations" } -MockWith { [String[]]@("", "") }
        (Get-OZOPendingReboot).PendingFileRename | Should -BeFalse
    }
    It "lists every signal in a fixed order" {
        Mock -ModuleName OZO -CommandName Test-OZORegistryKeyPresent -ParameterFilter { $PesterBoundParameters.Path -eq $script:CbsKey } -MockWith { $true }
        Mock -ModuleName OZO -CommandName Get-OZOUpdateAgentRebootRequired -MockWith { $true }
        Mock -ModuleName OZO -CommandName Get-OZORegistryValueData -ParameterFilter { $PesterBoundParameters.Path -eq $script:PendingKey } -MockWith { "NEW-PC" }
        @((Get-OZOPendingReboot).Signals) | Should -Be @("Component Based Servicing", "Windows Update", "Computer rename")
    }
    It "throws when a registry key that exists can't be read" {
        Mock -ModuleName OZO -CommandName Get-OZORegistryValueData -ParameterFilter { $PesterBoundParameters.Path -eq $script:ActiveKey } -MockWith { throw [System.Security.SecurityException]::new("denied") }
        { Get-OZOPendingReboot } | Should -Throw -ExpectedMessage "*denied*"
    }
    It "throws on another operating system, before reading anything" {
        Mock -ModuleName OZO -CommandName Test-OZOWindowsPlatform -MockWith { $false }
        { Get-OZOPendingReboot } | Should -Throw -ExceptionType ([System.PlatformNotSupportedException]) -ExpectedMessage "Get-OZOPendingReboot runs only on Windows."
        Should -Invoke -ModuleName OZO -CommandName Test-OZORegistryKeyPresent -Times 0 -Exactly
        Should -Invoke -ModuleName OZO -CommandName Get-OZOUpdateAgentRebootRequired -Times 0 -Exactly
    }
}

Describe "Get-OZOPendingReboot registry helpers" {
    BeforeAll {
        # Build a key in Pester's temporary registry hive
        $null = New-Item -Path "TestRegistry:\Pending" -Force
        $null = New-ItemProperty -Path "TestRegistry:\Pending" -Name "Name" -Value "LAB-PC" -PropertyType String
        $null = New-ItemProperty -Path "TestRegistry:\Pending" -Name "Multi" -Value @("a", "b") -PropertyType MultiString
        $script:KeyPath = (Get-Item -Path "TestRegistry:\Pending").PSPath
    }
    It "Test-OZORegistryKeyPresent returns True for a key and False for a missing one" {
        & $script:OZOModule { Param ($Path) Test-OZORegistryKeyPresent -Path $Path } $script:KeyPath | Should -BeTrue
        & $script:OZOModule { Param ($Path) Test-OZORegistryKeyPresent -Path ($Path + "\Missing") } $script:KeyPath | Should -BeFalse
    }
    It "Get-OZORegistryValueData returns a value's data, and `$null for a missing value or key" {
        & $script:OZOModule { Param ($Path) Get-OZORegistryValueData -Path $Path -Name "Name" } $script:KeyPath | Should -BeExactly "LAB-PC"
        @(& $script:OZOModule { Param ($Path) Get-OZORegistryValueData -Path $Path -Name "Multi" } $script:KeyPath) | Should -Be @("a", "b")
        & $script:OZOModule { Param ($Path) Get-OZORegistryValueData -Path $Path -Name "Missing" } $script:KeyPath | Should -BeNullOrEmpty
        & $script:OZOModule { Param ($Path) Get-OZORegistryValueData -Path ($Path + "\Missing") -Name "Name" } $script:KeyPath | Should -BeNullOrEmpty
    }
    It "Test-OZOWindowsPlatform returns True on Windows" {
        & $script:OZOModule { Test-OZOWindowsPlatform } | Should -BeTrue
    }
}
