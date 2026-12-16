# Parameters
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'The CIM mock runs inside the module; one global holds its profiles and is removed in AfterAll.')]
Param ()

BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    $script:Sid = "S-1-5-21-1-2-3-1001"
    # Profiles live in TestDrive, so the attribute checks read real folders, files and junctions
    $script:Root = (Get-Item -LiteralPath "TestDrive:\").FullName
}

AfterAll {
    Remove-Variable -Name OZOTestProfiles -Scope Global -ErrorAction SilentlyContinue
}

Describe "Get-OZOUserDownloadsPath" {
    BeforeEach {
        # Each SID's profile, as Win32_UserProfile returns it
        $global:OZOTestProfiles = @{}
        Mock -ModuleName OZO -CommandName Get-CimInstance -MockWith {
            [String]$Wanted = ([Regex]::Match($PesterBoundParameters.Filter, "SID='([^']*)'")).Groups[1].Value
            If ($global:OZOTestProfiles.ContainsKey($Wanted)) { $global:OZOTestProfiles[$Wanted] }
        }
        # A fresh profile folder for each test
        $script:Profile = Join-Path -Path $script:Root -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path $script:Profile
        $script:Downloads = Join-Path -Path $script:Profile -ChildPath "Downloads"
        $global:OZOTestProfiles[$script:Sid] = [PSCustomObject]@{ SID = $script:Sid; LocalPath = $script:Profile }
    }
    It "returns the Downloads folder in the account's profile" {
        $null = New-Item -ItemType Directory -Path $script:Downloads
        Get-OZOUserDownloadsPath -Sid $script:Sid | Should -BeExactly $script:Downloads
    }
    It "looks the profile up by SID in Win32_UserProfile" {
        $null = Get-OZOUserDownloadsPath -Sid $script:Sid
        Should -Invoke -ModuleName OZO -CommandName Get-CimInstance -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.ClassName -eq "Win32_UserProfile" -and $PesterBoundParameters.Filter -eq ("SID='" + $script:Sid + "'") }
    }
    It "accepts SIDs from the pipeline" {
        $null = New-Item -ItemType Directory -Path $script:Downloads
        $Other = Join-Path -Path $script:Root -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path (Join-Path -Path $Other -ChildPath "Downloads")
        $global:OZOTestProfiles["S-1-5-21-1-2-3-1002"] = [PSCustomObject]@{ SID = "S-1-5-21-1-2-3-1002"; LocalPath = $Other }
        @($script:Sid, "S-1-5-21-1-2-3-1002" | Get-OZOUserDownloadsPath) | Should -Be @($script:Downloads, (Join-Path -Path $Other -ChildPath "Downloads"))
    }
    It "returns nothing, without an error, when <Case>" -ForEach @(
        @{ Case = "there is no Downloads folder"; Setup = { } }
        @{ Case = "Downloads is a file"; Setup = { Set-Content -LiteralPath $script:Downloads -Value "x" } }
        @{ Case = "the account has no profile"; Setup = { $global:OZOTestProfiles.Clear() } }
        @{ Case = "the profile has no folder"; Setup = { $global:OZOTestProfiles[$script:Sid].LocalPath = "" } }
        @{ Case = "the profile can't be read"; Setup = { Mock -ModuleName OZO -CommandName Get-CimInstance -MockWith { throw "WMI is broken" } } }
    ) {
        . $Setup
        $Errors = $null
        @(Get-OZOUserDownloadsPath -Sid $script:Sid -ErrorVariable Errors).Count | Should -Be 0
        # -ErrorVariable also collects exceptions the function caught itself, so look for refusals by their IDs
        @($Errors | Where-Object { $_.FullyQualifiedErrorId -like "OZODownloadsPath*" }).Count | Should -Be 0
    }
    It "refuses a Downloads folder that is a junction, with a SecurityError naming it, and doesn't look inside" {
        $Target = Join-Path -Path $script:Root -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path $Target
        $null = New-Item -ItemType Junction -Path $script:Downloads -Value $Target
        $Errors = $null
        @(Get-OZOUserDownloadsPath -Sid $script:Sid -ErrorVariable Errors -ErrorAction SilentlyContinue).Count | Should -Be 0
        $Errors = @($Errors | Where-Object { $_.FullyQualifiedErrorId -like "OZODownloadsPath*" })
        $Errors.Count | Should -Be 1
        $Errors[0].FullyQualifiedErrorId | Should -BeLike "OZODownloadsPathIsLink,*"
        $Errors[0].CategoryInfo.Category | Should -Be ([System.Management.Automation.ErrorCategory]::SecurityError)
        $Errors[0].TargetObject | Should -BeExactly $script:Downloads
        $Errors[0].Exception.Message | Should -BeLike "*because it is a link*"
    }
    It "throws for a junction with -ErrorAction Stop, so a script can refuse it with its own message" {
        # The target is outside the profile; a junction to a folder that contains it would make a loop that TestDrive cleanup follows
        $Target = Join-Path -Path $script:Root -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path $Target
        $null = New-Item -ItemType Junction -Path $script:Downloads -Value $Target
        { Get-OZOUserDownloadsPath -Sid $script:Sid -ErrorAction Stop } | Should -Throw -ErrorId "OZODownloadsPathIsLink*"
    }
    It "refuses a dangling junction, whose target is gone, rather than treating it as missing" {
        $Target = Join-Path -Path $script:Root -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path $Target
        $null = New-Item -ItemType Junction -Path $script:Downloads -Value $Target
        [System.IO.Directory]::Delete($Target)
        { Get-OZOUserDownloadsPath -Sid $script:Sid -ErrorAction Stop } | Should -Throw -ErrorId "OZODownloadsPathIsLink*"
    }
    It "refuses a Downloads folder that is a directory symbolic link, with a SecurityError naming it" {
        $Target = Join-Path -Path $script:Root -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path $Target
        # Try to make the link; that needs elevation, or Developer Mode in PowerShell 7
        Try {
            $null = New-Item -ItemType SymbolicLink -Path $script:Downloads -Value $Target -ErrorAction Stop
            # Success
        } Catch {
            # Failure; this account can't make symbolic links here
            Set-ItResult -Skipped -Because ("this account can't create a symbolic link (it needs elevation, or Developer Mode in PowerShell 7): " + $_.Exception.Message)
        }
        $Errors = $null
        @(Get-OZOUserDownloadsPath -Sid $script:Sid -ErrorVariable Errors -ErrorAction SilentlyContinue).Count | Should -Be 0
        $Errors = @($Errors | Where-Object { $_.FullyQualifiedErrorId -like "OZODownloadsPath*" })
        $Errors.Count | Should -Be 1
        $Errors[0].FullyQualifiedErrorId | Should -BeLike "OZODownloadsPathIsLink,*"
        $Errors[0].CategoryInfo.Category | Should -Be ([System.Management.Automation.ErrorCategory]::SecurityError)
        $Errors[0].TargetObject | Should -BeExactly $script:Downloads
    }
    It "refuses a Downloads folder that can't be checked for a link" {
        # A NUL character makes GetAttributes fail on both editions, as an unreadable path would
        $global:OZOTestProfiles[$script:Sid].LocalPath = "C:\Users\bad" + [Char]0 + "name"
        $Errors = $null
        @(Get-OZOUserDownloadsPath -Sid $script:Sid -ErrorVariable Errors -ErrorAction SilentlyContinue).Count | Should -Be 0
        $Errors = @($Errors | Where-Object { $_.FullyQualifiedErrorId -like "OZODownloadsPath*" })
        $Errors.Count | Should -Be 1
        $Errors[0].FullyQualifiedErrorId | Should -BeLike "OZODownloadsPathUnchecked,*"
    }
    It "refuses a SID that isn't safe in the filter, before asking WMI: <Case>" -ForEach @(
        @{ Case = "a quote"; Sid = "S-1-5-21-1' OR SID LIKE '%" }
        @{ Case = "a trailing line feed"; Sid = "S-1-5-21-1-2-3-1001`n" }
        @{ Case = "an account name"; Sid = "LAB\alex" }
        @{ Case = "empty"; Sid = "" }
    ) {
        { Get-OZOUserDownloadsPath -Sid $Sid } | Should -Throw -ErrorId "ParameterArgumentValidationError*"
        Should -Invoke -ModuleName OZO -CommandName Get-CimInstance -Times 0 -Exactly
    }
    It "throws on another operating system, before asking WMI" {
        Mock -ModuleName OZO -CommandName Test-OZOWindowsPlatform -MockWith { $false }
        { Get-OZOUserDownloadsPath -Sid $script:Sid } | Should -Throw -ExceptionType ([System.PlatformNotSupportedException]) -ExpectedMessage "Get-OZOUserDownloadsPath runs only on Windows."
        Should -Invoke -ModuleName OZO -CommandName Get-CimInstance -Times 0 -Exactly
    }
}
