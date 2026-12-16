BeforeAll {
    # Load the module under test and the child-process helpers
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOChildProcess.ps1")
    # The 64-bit Windows PowerShell path the function must use, from the system's Windows folder
    $script:Sysnative = Join-Path -Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Windows)) -ChildPath "Sysnative\WindowsPowerShell\v1.0\powershell.exe"
    # The messages, exactly as OZO-AD-Windows-Enable-BitLocker, OZO-Windows-Event-Log-Provider-Setup and OZO-Windows-Support-Doctor log them
    $script:TextStill = "Still running in 32-bit PowerShell after relaunching; run this script from 64-bit Windows PowerShell."
    $script:TextNoScript = "Running in 32-bit PowerShell on 64-bit Windows, and the script file can't be found to relaunch it; run it from 64-bit Windows PowerShell."
    $script:TextRelaunching = "Running in 32-bit PowerShell on 64-bit Windows; relaunching in 64-bit Windows PowerShell."
}

Describe "Invoke-OZO64BitRelaunch" {
    BeforeEach {
        # A unique marker per test, so no test sees another's
        $script:Marker = "OZO_TEST_" + [Guid]::NewGuid().ToString("N").ToUpperInvariant() + "_RELAUNCHED"
        $script:Script = Join-Path -Path $TestDrive -ChildPath "my script.ps1"
        Set-Content -LiteralPath $script:Script -Value "exit 0"
        $script:Calls = [System.Collections.Generic.List[PSObject]]::new()
        $script:ChildExit = 0
        # Record each launch and the marker as the child would see it, and return the child's exit code; never start a process
        Mock -ModuleName OZO -CommandName Invoke-OZOProcess -MockWith {
            $script:Calls.Add([PSCustomObject]@{ FilePath = $FilePath; Arguments = $Arguments; Marker = [Environment]::GetEnvironmentVariable($script:Marker, "Process") })
            return $script:ChildExit
        }
    }
    AfterEach {
        [Environment]::SetEnvironmentVariable($script:Marker, $null, "Process")
    }
    It "R1 relaunches through Sysnative, marks the child, removes the mark and passes on exit code <Code>" -ForEach @(@{ Code = 0 }, @{ Code = 1 }, @{ Code = 3010 }, @{ Code = -1 }) {
        $script:ChildExit = $Code
        $Result = @(Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker)
        $Result.Count | Should -Be 1
        $Result[0].ExitCode | Should -BeOfType [Int32]
        $Result[0].ExitCode | Should -Be $Code
        $script:Calls.Count | Should -Be 1
        $script:Calls[0].FilePath | Should -BeExactly $script:Sysnative
        $script:Calls[0].Arguments | Should -BeLike ('*-File "' + $script:Script + '"*')
        $script:Calls[0].Marker | Should -BeExactly "1"
        [Environment]::GetEnvironmentVariable($script:Marker, "Process") | Should -BeNullOrEmpty -Because "the mark is removed again"
        @($Result[0].Messages).Count | Should -Be 2
        $Result[0].Messages[0].Level | Should -BeExactly "Information"
        $Result[0].Messages[0].Text | Should -BeExactly $script:TextRelaunching
        $Result[0].Messages[1].Level | Should -BeExactly "Information"
        $Result[0].Messages[1].Text | Should -BeExactly ("64-bit Windows PowerShell finished with exit code " + $Code + ".")
    }
    It "R2 passes on the named switches and values, and -WhatIf" {
        $null = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{ Remove = [Switch]$true; WhatIf = [Switch]$true; Name = "a b" } -MarkerName $script:Marker -SwitchName "Remove" -ValueName "Name"
        $script:Calls[0].Arguments | Should -BeExactly ('-NoProfile -ExecutionPolicy Bypass -File "' + $script:Script + '" -Name:"a b" -Remove -WhatIf')
    }
    It "R3 doesn't pass on switches that weren't given" {
        $null = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker -SwitchName "Remove"
        $script:Calls[0].Arguments | Should -Not -Match '-Remove|-WhatIf|-Confirm'
    }
    It "R4 refuses to relaunch again from a relaunched process, returns 1 and leaves the mark alone" {
        [Environment]::SetEnvironmentVariable($script:Marker, "1", "Process")
        $Result = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker
        $Result.ExitCode | Should -Be 1
        @($Result.Messages).Count | Should -Be 1
        $Result.Messages[0].Level | Should -BeExactly "Error"
        $Result.Messages[0].Text | Should -BeExactly $script:TextStill
        Should -Invoke -ModuleName OZO -CommandName Invoke-OZOProcess -Times 0 -Exactly
        [Environment]::GetEnvironmentVariable($script:Marker, "Process") | Should -BeExactly "1"
    }
    It "relaunches when the mark has another value than 1, as the scripts' copies did" {
        [Environment]::SetEnvironmentVariable($script:Marker, "0", "Process")
        (Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker).ExitCode | Should -Be 0
        $script:Calls.Count | Should -Be 1
    }
    It "R5 returns 1 with a clear message, and removes the mark, when 64-bit Windows PowerShell can't be started" {
        Mock -ModuleName OZO -CommandName Invoke-OZOProcess -MockWith { throw [System.ComponentModel.Win32Exception]::new(2) }
        $Result = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker
        $Result.ExitCode | Should -Be 1
        @($Result.Messages).Count | Should -Be 2
        $Result.Messages[0].Text | Should -BeExactly $script:TextRelaunching
        $Result.Messages[1].Level | Should -BeExactly "Error"
        $Result.Messages[1].Text | Should -BeExactly ("Unable to start " + $script:Sysnative + "; run this script from 64-bit Windows PowerShell. " + [System.ComponentModel.Win32Exception]::new(2).Message)
        [Environment]::GetEnvironmentVariable($script:Marker, "Process") | Should -BeNullOrEmpty
    }
    It "returns 1, without starting anything, when the script path is <Case>" -ForEach @(
        @{ Case = "empty"; Path = "" }
        @{ Case = "missing"; Path = "TestDrive:\missing.ps1" }
        @{ Case = "a folder"; Path = "TestDrive:\" }
    ) {
        $Result = Invoke-OZO64BitRelaunch -ScriptPath $Path -BoundParameters @{} -MarkerName $script:Marker
        $Result.ExitCode | Should -Be 1
        @($Result.Messages).Count | Should -Be 1
        $Result.Messages[0].Level | Should -BeExactly "Error"
        $Result.Messages[0].Text | Should -BeExactly $script:TextNoScript
        Should -Invoke -ModuleName OZO -CommandName Invoke-OZOProcess -Times 0 -Exactly
        [Environment]::GetEnvironmentVariable($script:Marker, "Process") | Should -BeNullOrEmpty
    }
    It "returns 1, and removes the mark, when a value can't be passed on" {
        $Result = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{ Name = @("a", "b") } -MarkerName $script:Marker -ValueName "Name"
        $Result.ExitCode | Should -Be 1
        $Result.Messages[-1].Level | Should -BeExactly "Error"
        $Result.Messages[-1].Text | Should -Match "^Unable to start .*collection"
        Should -Invoke -ModuleName OZO -CommandName Invoke-OZOProcess -Times 0 -Exactly
        [Environment]::GetEnvironmentVariable($script:Marker, "Process") | Should -BeNullOrEmpty
    }
    It "refuses a marker name that isn't a plain name: <Name>" -ForEach @(@{ Name = "" }, @{ Name = "A=B" }, @{ Name = "A B" }, @{ Name = "1ABC" }, @{ Name = "X`n" }) {
        { Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $Name } | Should -Throw
        Should -Invoke -ModuleName OZO -CommandName Invoke-OZOProcess -Times 0 -Exactly
    }
    It "refuses a switch or value name with a final newline (L1)" {
        { Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker -SwitchName "Reboot`n" } | Should -Throw
        { Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker -ValueName "Name`n" } | Should -Throw
        Should -Invoke -ModuleName OZO -CommandName Invoke-OZOProcess -Times 0 -Exactly
    }
    Context "-InheritExecutionPolicy (L2)" {
        It "passes the parent's effective policy, <Policy>, to the child instead of Bypass" -ForEach @(@{ Policy = "AllSigned" }, @{ Policy = "RemoteSigned" }) {
            $script:Policy = $Policy
            Mock -ModuleName OZO -CommandName Get-ExecutionPolicy -MockWith { return [Microsoft.PowerShell.ExecutionPolicy]$script:Policy }
            $Result = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{ Remove = [Switch]$true } -MarkerName $script:Marker -SwitchName "Remove" -InheritExecutionPolicy
            $Result.ExitCode | Should -Be 0
            $script:Calls[0].Arguments | Should -BeExactly ('-NoProfile -ExecutionPolicy ' + $Policy + ' -File "' + $script:Script + '" -Remove')
        }
        It "keeps -ExecutionPolicy Bypass, and doesn't read the policy, without it" {
            Mock -ModuleName OZO -CommandName Get-ExecutionPolicy -MockWith { return [Microsoft.PowerShell.ExecutionPolicy]::AllSigned }
            $null = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker
            $script:Calls[0].Arguments | Should -BeExactly ('-NoProfile -ExecutionPolicy Bypass -File "' + $script:Script + '"')
            Should -Invoke -ModuleName OZO -CommandName Get-ExecutionPolicy -Times 0 -Exactly
        }
    }
    It "writes nothing but its result: no host, warning, error or information output" {
        $Output = @(Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker 3>&1 2>&1 6>&1)
        $Output.Count | Should -Be 1
        $Output[0].PSObject.Properties.Name | Should -Be @("ExitCode", "Messages")
    }
    Context "MessageAction" {
        It "runs the script block for each message as it happens, the first before the child starts" {
            $script:Order = [System.Collections.Generic.List[String]]::new()
            Mock -ModuleName OZO -CommandName Invoke-OZOProcess -MockWith { $script:Order.Add("child"); return 3010 }
            $Result = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker -MessageAction { Param ($Level, $Text) $script:Order.Add($Level + ": " + $Text) }
            @($script:Order) | Should -BeExactly @(("Information: " + $script:TextRelaunching), "child", "Information: 64-bit Windows PowerShell finished with exit code 3010.")
            $Result.ExitCode | Should -Be 3010
            @($Result.Messages).Count | Should -Be 2
        }
        It "discards the script block's output, so the result stays one object" {
            $Result = @(Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker -MessageAction { Param ($Level, $Text) "noise"; $Level; $Text })
            $Result.Count | Should -Be 1
            $Result[0].ExitCode | Should -Be 0
        }
        It "runs it for an error too" {
            [Environment]::SetEnvironmentVariable($script:Marker, "1", "Process")
            $script:Seen = [System.Collections.Generic.List[String]]::new()
            $null = Invoke-OZO64BitRelaunch -ScriptPath $script:Script -BoundParameters @{} -MarkerName $script:Marker -MessageAction { Param ($Level, $Text) $script:Seen.Add($Level + "|" + $Text) }
            @($script:Seen) | Should -BeExactly @("Error|" + $script:TextStill)
        }
    }
}

Describe "Invoke-OZO64BitRelaunch from real 32-bit Windows PowerShell (W64)" {
    BeforeAll {
        $script:PowerShell32 = Join-Path -Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Windows)) -ChildPath "SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
        $script:Has32 = [Environment]::Is64BitOperatingSystem -and (Test-Path -LiteralPath $script:PowerShell32 -PathType Leaf)
        $script:Folder = Join-Path -Path $TestDrive -ChildPath "w64 folder"
        $null = New-Item -Path $script:Folder -ItemType Directory -Force
        $script:Report = Join-Path -Path $script:Folder -ChildPath "report.txt"
        $script:Script = Join-Path -Path $script:Folder -ChildPath "relaunch me.ps1"
        # A script that relaunches itself when it's 32-bit; the 64-bit run records what it got and exits with the code it was asked for
        Set-Content -LiteralPath $script:Script -Encoding ASCII -Value @(
            '[CmdletBinding(SupportsShouldProcess = $true)]',
            'Param ([String]$Name = "<unset>", [Switch]$Flag, [Switch]$Inherit, [Int32]$Code = 0)',
            ('Import-Module -Name ''' + $script:OZOModulePath + ''' -Force'),
            'If (Test-OZOWow64Process) {',
            '    $Relaunch = Invoke-OZO64BitRelaunch -ScriptPath $PSCommandPath -BoundParameters $PSBoundParameters -MarkerName "OZO_TEST_W64_RELAUNCHED" -SwitchName "Flag", "Inherit" -ValueName "Name", "Code" -InheritExecutionPolicy:$Inherit -MessageAction { Param ($Level, $Text) [Console]::Out.WriteLine($Level + ": " + $Text) }',
            '    exit $Relaunch.ExitCode',
            '}',
            ('[IO.File]::WriteAllLines(''' + $script:Report + ''', [String[]]@(("Is64=" + [Environment]::Is64BitProcess), ("Name=" + $Name), ("Flag=" + $Flag.IsPresent), ("WhatIf=" + [Boolean]$WhatIfPreference), ("Marker=" + $env:OZO_TEST_W64_RELAUNCHED), ("Policy=" + (Get-ExecutionPolicy))))'),
            'exit $Code'
        )
    }
    BeforeEach {
        If (-not $script:Has32) { Set-ItResult -Skipped -Because "this machine has no 32-bit Windows PowerShell" }
        Remove-Item -LiteralPath $script:Report -Force -ErrorAction SilentlyContinue
    }
    It "W64a relaunches in 64-bit Windows PowerShell and passes on exit code 0" {
        $Child = Invoke-OZOTestChild -FilePath $script:PowerShell32 -Arguments ("-NoProfile -ExecutionPolicy Bypass -File " + (ConvertTo-OZOQuotedArgument -Value $script:Script)) -RemovePSModulePath
        $Child.ExitCode | Should -Be 0 -Because $Child.Error
        $Child.Output | Should -Match "Information: Running in 32-bit PowerShell on 64-bit Windows; relaunching"
        $Child.Output | Should -Match "finished with exit code 0\."
        $Report = Get-Content -LiteralPath $script:Report
        $Report | Should -Contain "Is64=True"
        $Report | Should -Contain "Marker=1"
    }
    It "W64b passes on the 64-bit child's exit code 3010" {
        $Child = Invoke-OZOTestChild -FilePath $script:PowerShell32 -Arguments ("-NoProfile -ExecutionPolicy Bypass -File " + (ConvertTo-OZOQuotedArgument -Value $script:Script) + " -Code 3010") -RemovePSModulePath
        $Child.ExitCode | Should -Be 3010 -Because $Child.Error
        $Child.Output | Should -Match "finished with exit code 3010\."
    }
    It "W64c passes on a switch, a value that starts with a dash, and -WhatIf" {
        $Child = Invoke-OZOTestChild -FilePath $script:PowerShell32 -Arguments ("-NoProfile -ExecutionPolicy Bypass -File " + (ConvertTo-OZOQuotedArgument -Value $script:Script) + " -Flag -WhatIf -Name:" + (ConvertTo-OZOQuotedArgument -Value '-Flag "x" y\')) -RemovePSModulePath
        $Child.ExitCode | Should -Be 0 -Because $Child.Error
        $Report = Get-Content -LiteralPath $script:Report
        $Report | Should -Contain "Is64=True"
        $Report | Should -Contain 'Name=-Flag "x" y\'
        $Report | Should -Contain "Flag=True"
        $Report | Should -Contain "WhatIf=True"
    }
    It "W64d runs the 64-bit child under Bypass by default, and under the parent's RemoteSigned with -InheritExecutionPolicy (L2)" {
        # Group Policy would override both, so the check means something only without it
        If ([String](Get-ExecutionPolicy -Scope MachinePolicy) -ne "Undefined" -or [String](Get-ExecutionPolicy -Scope UserPolicy) -ne "Undefined") {
            Set-ItResult -Skipped -Because "Group Policy sets the execution policy here"
            return
        }
        $Child = Invoke-OZOTestChild -FilePath $script:PowerShell32 -Arguments ("-NoProfile -ExecutionPolicy RemoteSigned -File " + (ConvertTo-OZOQuotedArgument -Value $script:Script)) -RemovePSModulePath
        $Child.ExitCode | Should -Be 0 -Because $Child.Error
        Get-Content -LiteralPath $script:Report | Should -Contain "Policy=Bypass"
        Remove-Item -LiteralPath $script:Report -Force
        $Child = Invoke-OZOTestChild -FilePath $script:PowerShell32 -Arguments ("-NoProfile -ExecutionPolicy RemoteSigned -File " + (ConvertTo-OZOQuotedArgument -Value $script:Script) + " -Inherit") -RemovePSModulePath
        $Child.ExitCode | Should -Be 0 -Because $Child.Error
        $Report = Get-Content -LiteralPath $script:Report
        $Report | Should -Contain "Is64=True"
        $Report | Should -Contain "Policy=RemoteSigned"
    }
}
