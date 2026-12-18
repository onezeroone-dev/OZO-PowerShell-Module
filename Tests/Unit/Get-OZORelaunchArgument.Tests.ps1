BeforeAll {
    # Load the module under test and the child-process helpers
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOChildProcess.ps1")
    # A function that passes on its own $PSBoundParameters, as a script does
    Function Invoke-OZOTestBound {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '', Justification = 'Declares -WhatIf only so that $PSBoundParameters holds it, as a script relaunching itself has; it changes nothing.')]
        [CmdletBinding(SupportsShouldProcess = $true)]
        Param ([Switch]$Restart, [Switch]$SkipSecureBootCheck, [String]$GPOName, [String[]]$Many, [Hashtable]$Arguments = @{})
        return (Get-OZORelaunchArgument -ScriptPath "C:\Scripts\x.ps1" -BoundParameters $PSBoundParameters -HostArgument @() @Arguments)
    }
}

Describe "Get-OZORelaunchArgument" {
    Context "the command line" {
        It "starts with -NoProfile -ExecutionPolicy Bypass -File and the quoted script path" {
            Get-OZORelaunchArgument -ScriptPath "C:\My Scripts\x.ps1" -BoundParameters @{} -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\My Scripts\x.ps1"'
        }
        It "matches the command line of OZO Windows Support Doctor's own copy for <Case>" -ForEach @(
            @{ Case = "no switches"; Bound = @{}; Expected = '-NoProfile -ExecutionPolicy Bypass -File "C:\S\ozo-windows-support-doctor.ps1"' }
            @{ Case = "-Reboot -WhatIf"; Bound = @{ Reboot = [Switch]$true; WhatIf = [Switch]$true }; Expected = '-NoProfile -ExecutionPolicy Bypass -File "C:\S\ozo-windows-support-doctor.ps1" -Reboot -WhatIf' }
            @{ Case = "every switch"; Bound = @{ Debug = [Switch]$true; Verbose = [Switch]$true; Confirm = [Switch]$true; WhatIf = [Switch]$true; SkipNetworkAdapterReset = [Switch]$true; Reboot = [Switch]$true }; Expected = '-NoProfile -ExecutionPolicy Bypass -File "C:\S\ozo-windows-support-doctor.ps1" -Reboot -SkipNetworkAdapterReset -WhatIf -Confirm -Verbose -Debug' }
        ) {
            Get-OZORelaunchArgument -ScriptPath "C:\S\ozo-windows-support-doctor.ps1" -BoundParameters $Bound -SwitchName "Reboot", "SkipNetworkAdapterReset" -HostArgument @("C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe", "-File", "C:\S\ozo-windows-support-doctor.ps1") | Should -BeExactly $Expected
        }
        It "passes a string value as -Name:`"value`", before the switches" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ Restart = [Switch]$true; GPOName = "BitLocker Policy" } -SwitchName "Restart" -ValueName "GPOName" -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1" -GPOName:"BitLocker Policy" -Restart'
        }
        It "quotes a value with quotes and a trailing backslash" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ GPOName = 'a "b" c\' } -ValueName "GPOName" -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1" -GPOName:"a \"b\" c\\"'
        }
        It "passes an empty value as a separate empty argument, which the attached form would drop" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ GPOName = "" } -ValueName "GPOName" -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1" -GPOName ""'
        }
        It "passes a `$null value as an empty one" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ GPOName = $null } -ValueName "GPOName" -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1" -GPOName ""'
        }
        It "leaves out values and switches that weren't given (R3)" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -SwitchName "Restart" -ValueName "GPOName" -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1"'
        }
        It "leaves out switches given as false, -Confirm:`$false included" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ Restart = [Switch]$false; Confirm = [Switch]$false; WhatIf = $false } -SwitchName "Restart" -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1"'
        }
        It "passes on the common switches even when SwitchName is empty" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ WhatIf = [Switch]$true; Verbose = [Switch]$true } -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1" -WhatIf -Verbose'
        }
        It "doesn't pass on a parameter that isn't named" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ Secret = "s"; Restart = [Switch]$true } -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1"'
        }
        It "matches names without regard to case, and passes each switch once" {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ Restart = [Switch]$true; WhatIf = [Switch]$true } -SwitchName "restart", "RESTART", "whatif" -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1" -restart -whatif'
        }
        It "works with a real `$PSBoundParameters, including -WhatIf" {
            Invoke-OZOTestBound -Restart -GPOName "x y" -WhatIf -Arguments @{ SwitchName = "Restart", "SkipSecureBootCheck"; ValueName = "GPOName" } | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\Scripts\x.ps1" -GPOName:"x y" -Restart -WhatIf'
        }
        It "refuses a value that is a collection, which can't be one string" {
            { Invoke-OZOTestBound -Many "a", "b" -Arguments @{ ValueName = "Many" } } | Should -Throw -ExceptionType ([System.ArgumentException])
        }
        It "refuses a parameter name that isn't a plain name: <Name>" -ForEach @(
            @{ Name = "x y" }
            @{ Name = "-Restart" }
            @{ Name = "a;b" }
            @{ Name = 'x"' }
            @{ Name = "" }
            @{ Name = "Reboot`n" }
            @{ Name = "Reboot`r`n" }
        ) {
            { Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -SwitchName $Name -HostArgument @() } | Should -Throw
            { Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -ValueName $Name -HostArgument @() } | Should -Throw
        }
        It "refuses an empty script path" {
            { Get-OZORelaunchArgument -ScriptPath "" -BoundParameters @{} -HostArgument @() } | Should -Throw
        }
        It "keeps the positions of its scripts' copies: ScriptPath, BoundParameters, HostArgument" {
            Get-OZORelaunchArgument "C:\x.ps1" @{} @("-noni") | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -NonInteractive -File "C:\x.ps1"'
        }
    }
    Context "-NonInteractive" {
        It "passes on -NonInteractive for host arguments <Case>" -ForEach @(
            @{ Case = "with the executable path first"; HostArgs = @("C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe", "-NonInteractive", "-File", "x.ps1") }
            @{ Case = "without the executable path"; HostArgs = @("-NonInteractive", "-File", "x.ps1") }
            @{ Case = "-noni"; HostArgs = @("powershell.exe", "-noni", "-File", "x.ps1") }
            @{ Case = "/NonInteractive"; HostArgs = @("powershell.exe", "/NonInteractive", "-File", "x.ps1") }
            @{ Case = "after -ExecutionPolicy Bypass"; HostArgs = @("powershell.exe", "-ExecutionPolicy", "Bypass", "-NonInteractive", "-File", "x.ps1") }
            @{ Case = "-NONINTERACTIVE"; HostArgs = @("powershell.exe", "-NONINTERACTIVE", "-File", "x.ps1") }
        ) {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -HostArgument $HostArgs | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -NonInteractive -File "C:\x.ps1"'
        }
        It "doesn't pass on -NonInteractive for host arguments <Case>" -ForEach @(
            @{ Case = "without it"; HostArgs = @("powershell.exe", "-NoProfile", "-File", "x.ps1") }
            @{ Case = "with it after -File, where it belongs to the script"; HostArgs = @("powershell.exe", "-File", "x.ps1", "-NonInteractive") }
            @{ Case = "-non, too short"; HostArgs = @("powershell.exe", "-non", "-File", "x.ps1") }
            @{ Case = "empty"; HostArgs = @() }
        ) {
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -HostArgument $HostArgs | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1"'
        }
        It "reads this process's own arguments by default" {
            # This test process wasn't started with -NonInteractive before -File or -Command, unless the runner was; the oracle is the module's own reader
            $Expected = (& (Get-Module -Name OZO) { Test-OZOHostNonInteractive -ArgumentList @([Environment]::GetCommandLineArgs() | Select-Object -Skip 1) })
            ((Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{}) -match ' -NonInteractive ') | Should -Be $Expected
        }
    }
    Context "-InheritExecutionPolicy (L2)" {
        It "passes the effective policy <Policy> instead of Bypass" -ForEach @(@{ Policy = "AllSigned" }, @{ Policy = "RemoteSigned" }, @{ Policy = "Restricted" }, @{ Policy = "Unrestricted" }, @{ Policy = "Bypass" }) {
            $script:Policy = $Policy
            Mock -ModuleName OZO -CommandName Get-ExecutionPolicy -MockWith { return [Microsoft.PowerShell.ExecutionPolicy]$script:Policy }
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{ Restart = [Switch]$true } -SwitchName "Restart" -HostArgument @("powershell.exe", "-noni", "-File", "x.ps1") -InheritExecutionPolicy | Should -BeExactly ('-NoProfile -ExecutionPolicy ' + $Policy + ' -NonInteractive -File "C:\x.ps1" -Restart')
            Should -Invoke -ModuleName OZO -CommandName Get-ExecutionPolicy -Times 1 -Exactly -ParameterFilter { $null -eq $Scope }
        }
        It "leaves out -ExecutionPolicy when the effective policy is Undefined, so the child works it out the same way" {
            Mock -ModuleName OZO -CommandName Get-ExecutionPolicy -MockWith { return [Microsoft.PowerShell.ExecutionPolicy]::Undefined }
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -HostArgument @() -InheritExecutionPolicy | Should -BeExactly '-NoProfile -File "C:\x.ps1"'
        }
        It "keeps -ExecutionPolicy Bypass, and doesn't read the policy, without it or given as false" {
            Mock -ModuleName OZO -CommandName Get-ExecutionPolicy -MockWith { return [Microsoft.PowerShell.ExecutionPolicy]::AllSigned }
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -HostArgument @() | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1"'
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -HostArgument @() -InheritExecutionPolicy:$false | Should -BeExactly '-NoProfile -ExecutionPolicy Bypass -File "C:\x.ps1"'
            Should -Invoke -ModuleName OZO -CommandName Get-ExecutionPolicy -Times 0 -Exactly
        }
        It "reads this session's real effective policy" {
            $Expected = [String](Get-ExecutionPolicy)
            Get-OZORelaunchArgument -ScriptPath "C:\x.ps1" -BoundParameters @{} -HostArgument @() -InheritExecutionPolicy | Should -BeExactly ('-NoProfile -ExecutionPolicy ' + $Expected + ' -File "C:\x.ps1"')
        }
    }
    Context "round trip through a real child script" {
        BeforeAll {
            $script:Executable = (Get-Process -Id $PID).Path
            $script:Folder = Join-Path -Path $TestDrive -ChildPath "child folder"
            $null = New-Item -Path $script:Folder -ItemType Directory -Force
            $script:Output = Join-Path -Path $script:Folder -ChildPath "bound.txt"
            $script:Child = Join-Path -Path $script:Folder -ChildPath "child.ps1"
            # The child records what PowerShell bound to its parameters, Base64-encoded so any text survives
            Set-Content -LiteralPath $script:Child -Encoding ASCII -Value @(
                '[CmdletBinding(SupportsShouldProcess = $true)]',
                'Param ([String]$GPOName = "<unset>", [String]$Other = "<unset>", [Switch]$Restart)',
                '$Lines = @(("GPOName=" + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($GPOName))), ("Other=" + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Other))), ("Restart=" + $Restart.IsPresent), ("WhatIf=" + [Boolean]$WhatIfPreference))',
                ('[IO.File]::WriteAllLines(''' + $script:Output + ''', [String[]]$Lines)'),
                'exit 0'
            )
            Function Get-OZOTestBound {
                $Result = @{}
                ForEach ($Line in [IO.File]::ReadAllLines($script:Output)) {
                    $Name, $Value = $Line -split '=', 2
                    If ($Name -in "GPOName", "Other") { $Value = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Value)) }
                    $Result[$Name] = $Value
                }
                return $Result
            }
        }
        BeforeEach {
            Remove-Item -LiteralPath $script:Output -Force -ErrorAction SilentlyContinue
        }
        It "binds the value <Case> unchanged in the child" -ForEach @(
            @{ Case = "with spaces"; Value = "BitLocker Policy" }
            @{ Case = "that starts with a dash and names a switch"; Value = "-Restart" }
            @{ Case = "that starts with an en dash"; Value = ([String][Char]0x2013 + "Restart") }
            @{ Case = "that tries to close the quote and add a switch"; Value = 'x" -Restart -Other "y' }
            @{ Case = "with a trailing backslash"; Value = 'C:\Policies\' }
            @{ Case = "with PowerShell syntax"; Value = '$(Write-Output pwned); $env:PATH' }
            @{ Case = "that is empty"; Value = "" }
            @{ Case = "with a colon"; Value = "a:b" }
            @{ Case = "with a backslash before a final newline"; Value = ('x\' + "`n") }
        ) {
            $Arguments = Get-OZORelaunchArgument -ScriptPath $script:Child -BoundParameters @{ GPOName = $Value } -SwitchName "Restart" -ValueName "GPOName" -HostArgument @()
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments $Arguments -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.ExitCode | Should -Be 0 -Because $Child.Error
            $Bound = Get-OZOTestBound
            $Bound["GPOName"] | Should -BeExactly $Value
            $Bound["Other"] | Should -BeExactly "<unset>"
            $Bound["Restart"] | Should -BeExactly "False"
        }
        It "is needed: the separate form -GPOName `"-Restart`" fails in the child (control)" {
            $Arguments = '-NoProfile -ExecutionPolicy Bypass -File ' + (ConvertTo-OZOQuotedArgument -Value $script:Child) + ' -GPOName "-Restart"'
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments $Arguments -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.ExitCode | Should -Not -Be 0
            Test-Path -LiteralPath $script:Output | Should -BeFalse
        }
        It "with -InheritExecutionPolicy under AllSigned, the child refuses the unsigned script that Bypass would run (L2)" {
            # A Group Policy setting overrides the command line, and only Windows enforces the policy, so the check means something only without them
            If ([System.Environment]::OSVersion.Platform -ne [System.PlatformID]::Win32NT -or [String](Get-ExecutionPolicy -Scope MachinePolicy) -ne "Undefined" -or [String](Get-ExecutionPolicy -Scope UserPolicy) -ne "Undefined") {
                Set-ItResult -Skipped -Because "Group Policy sets the execution policy here, or this isn't Windows"
                return
            }
            Mock -ModuleName OZO -CommandName Get-ExecutionPolicy -MockWith { return [Microsoft.PowerShell.ExecutionPolicy]::AllSigned }
            $Arguments = Get-OZORelaunchArgument -ScriptPath $script:Child -BoundParameters @{ GPOName = "p" } -ValueName "GPOName" -HostArgument @() -InheritExecutionPolicy
            $Arguments | Should -BeLike "-NoProfile -ExecutionPolicy AllSigned -File *"
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments $Arguments -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.ExitCode | Should -Not -Be 0
            Test-Path -LiteralPath $script:Output | Should -BeFalse -Because "the unsigned child mustn't run"
        }
        It "binds switches, -WhatIf included, in the child" {
            $Arguments = Get-OZORelaunchArgument -ScriptPath $script:Child -BoundParameters @{ Restart = [Switch]$true; WhatIf = [Switch]$true; GPOName = "p" } -SwitchName "Restart" -ValueName "GPOName" -HostArgument @()
            $Child = Invoke-OZOTestChild -FilePath $script:Executable -Arguments $Arguments -RemovePSModulePath:($PSVersionTable.PSEdition -eq "Desktop")
            $Child.ExitCode | Should -Be 0 -Because $Child.Error
            $Bound = Get-OZOTestBound
            $Bound["GPOName"] | Should -BeExactly "p"
            $Bound["Restart"] | Should -BeExactly "True"
            $Bound["WhatIf"] | Should -BeExactly "True"
        }
    }
}
