# Parameters
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'The signature mock runs inside the module; one global holds the fake signatures by file name and is removed in AfterAll.')]
Param ()

BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    $script:Allowed = "0123456789ABCDEF0123456789ABCDEF01234567"
    # New-OZOTestSignature function; builds a fake signature with the properties the function reads
    Function New-OZOTestSignature {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Creates an object in memory; changes no system state.")]
        Param ([String]$Status = "Valid", [AllowEmptyString()][String]$Thumbprint = $script:Allowed, [Boolean]$Timestamped = $true)
        $Signer = $null
        If ([String]::IsNullOrEmpty($Thumbprint) -eq $false) { $Signer = [PSCustomObject]@{ Thumbprint = $Thumbprint } }
        $Stamper = $null
        If ($Timestamped -eq $true) { $Stamper = [PSCustomObject]@{ Thumbprint = "FEDCBA" } }
        [PSCustomObject]@{ Status = $Status; SignerCertificate = $Signer; TimeStamperCertificate = $Stamper }
    }
}

AfterAll {
    Remove-Variable -Name OZOTestSignatures -Scope Global -ErrorAction SilentlyContinue
}

Describe "Test-OZOModuleSignature" {
    BeforeEach {
        # A module folder with code files, data files, a subfolder and a hidden file; every code file is validly signed unless a test says otherwise
        $script:Folder = Join-Path -Path $TestDrive -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path (Join-Path -Path $script:Folder -ChildPath "en-US")
        $null = New-Item -ItemType Directory -Path (Join-Path -Path $script:Folder -ChildPath "bin")
        ForEach ($Name in @("OZO.psd1", "OZO.psm1", "LICENSE", "README.md", "en-US\about_OZO.help.txt", "en-US\OZO-help.xml", "bin\Helper.DLL", "OZO.Format.ps1xml", "Hidden.ps1")) {
            Set-Content -LiteralPath (Join-Path -Path $script:Folder -ChildPath $Name) -Value "x"
        }
        (Get-Item -LiteralPath (Join-Path -Path $script:Folder -ChildPath "Hidden.ps1")).Attributes = "Hidden"
        $global:OZOTestSignatures = @{}
        Mock -ModuleName OZO -CommandName Get-AuthenticodeSignature -MockWith {
            [String]$Name = Split-Path -Path ([String]@($PesterBoundParameters.LiteralPath)[0]) -Leaf
            If ($global:OZOTestSignatures.ContainsKey($Name)) { $global:OZOTestSignatures[$Name] } Else { New-OZOTestSignature }
        }
    }
    It "passes every code file, hidden and in subfolders, and skips data files" {
        $Results = @(Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed)
        @($Results | Where-Object { $_.Result -ne "Pass" }).Count | Should -Be 0
        @($Results | ForEach-Object { Split-Path -Path $_.Path -Leaf } | Sort-Object) | Should -Be @("Helper.DLL", "Hidden.ps1", "OZO.Format.ps1xml", "OZO.psd1", "OZO.psm1")
        $Results[0].Detail | Should -BeExactly ("Signed by " + $script:Allowed)
        @($Results[0].PSObject.Properties.Name) | Should -Be @("Result", "Path", "Detail")
    }
    It "checks every code extension: <_>" -ForEach @(".ps1", ".psm1", ".psd1", ".ps1xml", ".cdxml", ".cat", ".dll", ".exe") {
        Set-Content -LiteralPath (Join-Path -Path $script:Folder -ChildPath ("Extra" + $_)) -Value "x"
        $global:OZOTestSignatures[("Extra" + $_)] = New-OZOTestSignature -Status "NotSigned" -Thumbprint ""
        @(Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed | Where-Object { $_.Result -eq "Fail" } | ForEach-Object { Split-Path -Path $_.Path -Leaf }) | Should -Be @("Extra" + $_)
    }
    It "compares thumbprints without regard to case" {
        @(Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed.ToLowerInvariant() | Where-Object { $_.Result -ne "Pass" }).Count | Should -Be 0
    }
    It "fails a file that <Case>" -ForEach @(
        @{ Case = "isn't signed"; Signature = @{ Status = "NotSigned"; Thumbprint = ""; Timestamped = $false }; Detail = "Status NotSigned; signer none; timestamped False" }
        @{ Case = "was changed after signing"; Signature = @{ Status = "HashMismatch" }; Detail = "Status HashMismatch; signer 0123456789ABCDEF0123456789ABCDEF01234567; timestamped True" }
        @{ Case = "was signed by another certificate"; Signature = @{ Thumbprint = "AAAA" }; Detail = "Status Valid; signer AAAA; timestamped True" }
        @{ Case = "has no timestamp"; Signature = @{ Timestamped = $false }; Detail = "Status Valid; signer 0123456789ABCDEF0123456789ABCDEF01234567; timestamped False" }
    ) {
        $global:OZOTestSignatures["OZO.psm1"] = New-OZOTestSignature @Signature
        $Fails = @(Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed | Where-Object { $_.Result -eq "Fail" })
        $Fails.Count | Should -Be 1
        $Fails[0].Path | Should -BeExactly (Join-Path -Path $script:Folder -ChildPath "OZO.psm1")
        $Fails[0].Detail | Should -BeExactly $Detail
    }
    It "regression: fails a Valid signature with no signer, even when 'none' is listed as a thumbprint" {
        $global:OZOTestSignatures["OZO.psm1"] = New-OZOTestSignature -Thumbprint ""
        $Fails = @(Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed, "none" | Where-Object { $_.Result -eq "Fail" })
        $Fails.Count | Should -Be 1
        $Fails[0].Detail | Should -BeExactly "Status Valid; signer none; timestamped True"
    }
    It "fails a file whose signature can't be read, and carries on" {
        Mock -ModuleName OZO -CommandName Get-AuthenticodeSignature -ParameterFilter { [String]@($PesterBoundParameters.LiteralPath)[0] -like "*OZO.psm1" } -MockWith { throw "Access is denied." }
        $Results = @(Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed)
        @($Results | Where-Object { $_.Result -eq "Fail" }).Detail | Should -Be @("Unable to read the signature: Access is denied.")
        @($Results | Where-Object { $_.Result -eq "Pass" }).Count | Should -Be 4
    }
    It "fails a junction inside the folder" {
        $null = New-Item -ItemType Junction -Path (Join-Path -Path $script:Folder -ChildPath "Linked") -Value (Join-Path -Path $script:Folder -ChildPath "en-US")
        $Fails = @(Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed | Where-Object { $_.Result -eq "Fail" })
        $Fails.Count | Should -Be 1
        $Fails[0].Path | Should -BeExactly (Join-Path -Path $script:Folder -ChildPath "Linked")
        $Fails[0].Detail | Should -BeExactly "Link or junction"
    }
    It "fails the folder itself when it is a junction" {
        $Link = Join-Path -Path $TestDrive -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Junction -Path $Link -Value $script:Folder
        $Fails = @(Test-OZOModuleSignature -Path $Link -Thumbprint $script:Allowed | Where-Object { $_.Result -eq "Fail" })
        $Fails.Count | Should -Be 1
        $Fails[0].Path | Should -BeExactly $Link
        $Fails[0].Detail | Should -BeExactly "Link or junction"
    }
    It "fails each required file that is missing" {
        $Fails = @(Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed -RequiredFile "OZO.psd1", "OZO.psm1", "Missing.psm1", "bin\Gone.dll" | Where-Object { $_.Result -eq "Fail" })
        @($Fails.Path) | Should -Be @((Join-Path -Path $script:Folder -ChildPath "Missing.psm1"), (Join-Path -Path $script:Folder -ChildPath "bin\Gone.dll"))
        @($Fails.Detail | Select-Object -Unique) | Should -Be @("Missing")
    }
    It "returns nothing for a folder with no code files" {
        $Empty = Join-Path -Path $TestDrive -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path $Empty
        Set-Content -LiteralPath (Join-Path -Path $Empty -ChildPath "notes.txt") -Value "x"
        @(Test-OZOModuleSignature -Path $Empty -Thumbprint $script:Allowed).Count | Should -Be 0
    }
    It "throws when the folder doesn't exist" {
        { Test-OZOModuleSignature -Path (Join-Path -Path $TestDrive -ChildPath "missing") -Thumbprint $script:Allowed } | Should -Throw
    }
    It "takes Path, Thumbprint and RequiredFile by position, as before" {
        $Fails = @(Test-OZOModuleSignature $script:Folder $script:Allowed "Missing.psm1" | Where-Object { $_.Result -eq "Fail" })
        $Fails.Detail | Should -Be @("Missing")
    }
    It "throws on another operating system, before reading the folder" {
        Mock -ModuleName OZO -CommandName Test-OZOWindowsPlatform -MockWith { $false }
        { Test-OZOModuleSignature -Path $script:Folder -Thumbprint $script:Allowed } | Should -Throw -ExceptionType ([System.PlatformNotSupportedException]) -ExpectedMessage "Test-OZOModuleSignature runs only on Windows."
        Should -Invoke -ModuleName OZO -CommandName Get-AuthenticodeSignature -Times 0 -Exactly
    }
}

Describe "Test-OZOModuleSignature on real files" {
    It "fails a real unsigned script" {
        $Folder = Join-Path -Path $TestDrive -ChildPath ([Guid]::NewGuid().Guid)
        $null = New-Item -ItemType Directory -Path $Folder
        Set-Content -LiteralPath (Join-Path -Path $Folder -ChildPath "Unsigned.psm1") -Value "'x'"
        $Results = @(Test-OZOModuleSignature -Path $Folder -Thumbprint "0123456789ABCDEF0123456789ABCDEF01234567")
        $Results.Count | Should -Be 1
        $Results[0].Result | Should -Be "Fail"
        $Results[0].Detail | Should -BeExactly "Status NotSigned; signer none; timestamped False"
    }
}
