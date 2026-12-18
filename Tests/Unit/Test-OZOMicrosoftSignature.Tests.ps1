# Parameters
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'The signature mock runs inside the module; one global holds the fake signature and is removed in AfterAll.')]
Param ()

BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # Subjects and issuers as real Microsoft certificates show them (checked on this computer's files, 2026-12-15)
    $script:CorpSubject = "CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, S=Washington, C=US"
    $script:WindowsSubject = "CN=Microsoft Windows, O=Microsoft Corporation, L=Redmond, S=Washington, C=US"
    $script:KitsSubject = "CN=Microsoft Windows Kits Publisher, OU=MOPR, O=Microsoft Corporation, L=Redmond, S=Washington, C=US"
    $script:CorpIssuer = "CN=Microsoft Code Signing PCA 2024, O=Microsoft Corporation, C=US"
    # One RSA key signs every test certificate; making a key is the slow part
    $script:Key = [System.Security.Cryptography.RSA]::Create(2048)
    $script:Generator = [System.Security.Cryptography.X509Certificates.X509SignatureGenerator]::CreateForRSA($script:Key, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
    # New-OZOTestCertificate function; builds a real certificate in memory with the subject and issuer given, trusted nowhere
    Function New-OZOTestCertificate {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Creates an object in memory; changes no system state.")]
        Param ([String]$Subject, [String]$Issuer)
        $Request = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new([System.Security.Cryptography.X509Certificates.X500DistinguishedName]::new($Subject), $script:Key, [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
        $Request.Create([System.Security.Cryptography.X509Certificates.X500DistinguishedName]::new($Issuer), $script:Generator, [DateTimeOffset]::Now.AddDays(-1), [DateTimeOffset]::Now.AddDays(1), [Byte[]](1, 2, 3))
    }
    # New-OZOTestSignature function; builds a fake signature, with a real signer certificate, with the properties the function reads
    Function New-OZOTestSignature {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Creates an object in memory; changes no system state.")]
        Param ([String]$Status = "Valid", [String]$Subject, [String]$Issuer)
        [PSCustomObject]@{ Status = $Status; SignerCertificate = (New-OZOTestCertificate -Subject $Subject -Issuer $Issuer) }
    }
}

AfterAll {
    Remove-Variable -Name OZOTestSignature -Scope Global -ErrorAction SilentlyContinue
}

Describe "Test-OZOMicrosoftSignature" {
    BeforeEach {
        $global:OZOTestSignature = New-OZOTestSignature -Subject $script:CorpSubject -Issuer $script:CorpIssuer
        Mock -ModuleName OZO -CommandName Get-AuthenticodeSignature -MockWith { $global:OZOTestSignature }
    }
    It "accepts a valid signature from Microsoft Corporation, issued by Microsoft" {
        $Result = Test-OZOMicrosoftSignature -Path "C:\Temp\adksetup.exe"
        $Result.Valid | Should -BeTrue
        $Result.Reason | Should -BeExactly ""
        @($Result.PSObject.Properties.Name) | Should -Be @("Valid", "Reason")
    }
    It "reads the signature of exactly the path given, without wildcards" {
        $null = Test-OZOMicrosoftSignature -Path "C:\Temp\[x]setup.exe"
        Should -Invoke -ModuleName OZO -CommandName Get-AuthenticodeSignature -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.LiteralPath -eq "C:\Temp\[x]setup.exe" }
    }
    It "refuses a signature whose status is <Status>" -ForEach @(
        @{ Status = "NotSigned" }
        @{ Status = "HashMismatch" }
        @{ Status = "NotTrusted" }
        @{ Status = "UnknownError" }
    ) {
        $global:OZOTestSignature.Status = $Status
        $Result = Test-OZOMicrosoftSignature -Path "C:\Temp\x.exe"
        $Result.Valid | Should -BeFalse
        $Result.Reason | Should -BeExactly ("its Authenticode signature is " + $Status + ".")
    }
    It "refuses a signer that <Case>" -ForEach @(
        @{ Case = "is Microsoft Windows, by default"; Subject = "CN=Microsoft Windows, O=Microsoft Corporation, L=Redmond, S=Washington, C=US"; Issuer = "CN=Microsoft Windows Production PCA 2026 RSA2048-SHA256, O=Microsoft Corporation, C=US" }
        @{ Case = "has another organization"; Subject = "CN=Microsoft Corporation, O=Contoso, C=US"; Issuer = "CN=Microsoft Code Signing PCA 2024, O=Microsoft Corporation, C=US" }
        @{ Case = "was issued by another organization"; Subject = "CN=Microsoft Corporation, O=Microsoft Corporation, C=US"; Issuer = "CN=Microsoft Code Signing PCA 2024, O=Contoso, C=US" }
        @{ Case = "has a longer common name"; Subject = "CN=Microsoft Corporation Ltd, O=Microsoft Corporation, C=US"; Issuer = "CN=PCA, O=Microsoft Corporation, C=US" }
        @{ Case = "hides the name in another attribute"; Subject = "CN=Contoso, OU=CN=Microsoft Corporation, OU=O=Microsoft Corporation, O=Contoso"; Issuer = "CN=PCA, O=Microsoft Corporation, C=US" }
        @{ Case = "has no subject"; Subject = ""; Issuer = "" }
        @{ Case = "regression: hides the names in a quoted value"; Subject = 'CN=Microsoft Corporation, OU="a, O=Microsoft Corporation, b", O=Contoso'; Issuer = "CN=PCA, O=Microsoft Corporation, C=US" }
        @{ Case = "regression: has the issuer's name in a quoted value"; Subject = "CN=Microsoft Corporation, O=Microsoft Corporation, C=US"; Issuer = 'CN=PCA, OU="a, O=Microsoft Corporation, b", O=Contoso' }
        @{ Case = "regression: has a second common name"; Subject = "CN=Contoso, CN=Microsoft Corporation, O=Microsoft Corporation, C=US"; Issuer = "CN=PCA, O=Microsoft Corporation, C=US" }
        @{ Case = "regression: has a second organization"; Subject = "CN=Microsoft Corporation, O=Contoso, O=Microsoft Corporation, C=US"; Issuer = "CN=PCA, O=Microsoft Corporation, C=US" }
        @{ Case = "has no organization"; Subject = "CN=Microsoft Corporation, C=US"; Issuer = "CN=PCA, O=Microsoft Corporation, C=US" }
        @{ Case = "was issued by a CA with a second organization, Microsoft's first"; Subject = "CN=Microsoft Corporation, O=Microsoft Corporation, C=US"; Issuer = "CN=PCA, O=Microsoft Corporation, O=Contoso, C=US" }
        @{ Case = "was issued by a CA with a second organization, Microsoft's last"; Subject = "CN=Microsoft Corporation, O=Microsoft Corporation, C=US"; Issuer = "CN=PCA, O=Contoso, O=Microsoft Corporation, C=US" }
    ) {
        $global:OZOTestSignature = New-OZOTestSignature -Subject $Subject -Issuer $Issuer
        $Result = Test-OZOMicrosoftSignature -Path "C:\Temp\x.exe"
        $Result.Valid | Should -BeFalse
        # The reason shows the names as Windows formats them, which quotes a value that holds a separator
        $Result.Reason | Should -BeExactly ("it is signed by '" + $global:OZOTestSignature.SignerCertificate.Subject + "', issued by '" + $global:OZOTestSignature.SignerCertificate.Issuer + "', not Microsoft Corporation.")
    }
    It "accepts the names in a multi-valued attribute, and an organization in another case" {
        $global:OZOTestSignature = New-OZOTestSignature -Subject "CN=Microsoft Corporation + O=microsoft corporation, C=US" -Issuer $script:CorpIssuer
        (Test-OZOMicrosoftSignature -Path "C:\Temp\x.exe").Valid | Should -BeTrue
    }
    It "refuses a valid signature with <Case>" -ForEach @(
        @{ Case = "no signer certificate"; Signer = $null }
        @{ Case = "a signer that isn't a certificate"; Signer = [PSCustomObject]@{ Subject = "CN=Microsoft Corporation, O=Microsoft Corporation"; Issuer = "CN=PCA, O=Microsoft Corporation" } }
    ) {
        $global:OZOTestSignature = [PSCustomObject]@{ Status = "Valid"; SignerCertificate = $Signer }
        (Test-OZOMicrosoftSignature -Path "C:\Temp\x.exe").Valid | Should -BeFalse
    }
    It "accepts the common names given with -CommonName" {
        $global:OZOTestSignature = New-OZOTestSignature -Subject $script:KitsSubject -Issuer "CN=Microsoft Code Signing PCA 2010, O=Microsoft Corporation, L=Redmond, S=Washington, C=US"
        (Test-OZOMicrosoftSignature -Path "C:\Temp\signtool.exe").Valid | Should -BeFalse
        (Test-OZOMicrosoftSignature -Path "C:\Temp\signtool.exe" -CommonName "Microsoft Corporation", "Microsoft Windows Kits Publisher").Valid | Should -BeTrue
    }
    It "matches -CommonName literally, not as a pattern" {
        (Test-OZOMicrosoftSignature -Path "C:\Temp\x.exe" -CommonName "Microsoft.Corporation").Valid | Should -BeFalse
        (Test-OZOMicrosoftSignature -Path "C:\Temp\x.exe" -CommonName ".*").Valid | Should -BeFalse
    }
    It "returns Valid False, without throwing, when the signature can't be read" {
        Mock -ModuleName OZO -CommandName Get-AuthenticodeSignature -MockWith { throw [System.UnauthorizedAccessException]::new("Access is denied.") }
        $Result = Test-OZOMicrosoftSignature -Path "C:\Temp\x.exe" -ErrorAction Stop
        $Result.Valid | Should -BeFalse
        $Result.Reason | Should -BeExactly "its Authenticode signature can't be read (Access is denied.)."
    }
    It "throws on another operating system, before reading the signature" {
        Mock -ModuleName OZO -CommandName Test-OZOWindowsPlatform -MockWith { $false }
        { Test-OZOMicrosoftSignature -Path "C:\Temp\x.exe" } | Should -Throw -ExceptionType ([System.PlatformNotSupportedException]) -ExpectedMessage "Test-OZOMicrosoftSignature runs only on Windows."
        Should -Invoke -ModuleName OZO -CommandName Get-AuthenticodeSignature -Times 0 -Exactly
    }
}

Describe "Test-OZOMicrosoftSignature on real files" {
    # These read real signatures on this computer, so the subject and issuer matching is proved against real certificates
    It "refuses a file that doesn't exist, without throwing" {
        $Result = Test-OZOMicrosoftSignature -Path (Join-Path -Path $TestDrive -ChildPath "missing.exe") -ErrorAction Stop
        $Result.Valid | Should -BeFalse
        $Result.Reason | Should -BeLike "its Authenticode signature can't be read (*"
    }
    It "refuses an unsigned file" {
        $File = Join-Path -Path $TestDrive -ChildPath "unsigned.ps1"
        Set-Content -LiteralPath $File -Value "'x'"
        (Test-OZOMicrosoftSignature -Path $File).Reason | Should -BeExactly "its Authenticode signature is NotSigned."
    }
    It "accepts Windows PowerShell only as Microsoft Windows, which signs Windows' own files" {
        $PowerShell = Join-Path -Path ([System.Environment]::GetFolderPath([System.Environment+SpecialFolder]::System)) -ChildPath "WindowsPowerShell\v1.0\powershell.exe"
        (Test-OZOMicrosoftSignature -Path $PowerShell).Valid | Should -BeFalse
        (Test-OZOMicrosoftSignature -Path $PowerShell -CommonName "Microsoft Windows").Valid | Should -BeTrue
    }
}

Describe "Get-OZODistinguishedNameValue" {
    BeforeAll {
        # Get-OZOTestNameValue function; encodes a name as Windows does, with the flags given, and reads one attribute from it inside the module
        Function Get-OZOTestNameValue {
            Param ([String]$Name, [String]$Oid, [System.Security.Cryptography.X509Certificates.X500DistinguishedNameFlags]$Flags = "None")
            $Raw = [System.Security.Cryptography.X509Certificates.X500DistinguishedName]::new($Name, $Flags).RawData
            & $script:OZOModule { Param ($Raw, $Oid) Get-OZODistinguishedNameValue -RawData $Raw -Oid $Oid } $Raw $Oid
        }
    }
    It "returns each value of the attribute, in order, and nothing for an attribute that isn't there" {
        @(Get-OZOTestNameValue -Name "CN=a, OU=one, OU=two, O=b" -Oid "2.5.4.11") | Should -Be @("one", "two")
        @(Get-OZOTestNameValue -Name "CN=a, O=b" -Oid "2.5.4.11").Count | Should -Be 0
    }
    It "reads a quoted value as one value of its own attribute" {
        @(Get-OZOTestNameValue -Name 'CN=a, OU="x, O=Microsoft Corporation, y", O=Contoso' -Oid "2.5.4.10") | Should -Be @("Contoso")
        @(Get-OZOTestNameValue -Name 'CN=a, OU="x, O=Microsoft Corporation, y", O=Contoso' -Oid "2.5.4.11") | Should -Be @("x, O=Microsoft Corporation, y")
    }
    It "decodes the string type that <Flags> gives" -ForEach @(
        @{ Flags = "None" }
        @{ Flags = "UseUTF8Encoding" }
        @{ Flags = "ForceUTF8Encoding" }
        @{ Flags = "UseT61Encoding" }
    ) {
        @(Get-OZOTestNameValue -Name "CN=Caf$([char]0xE9) Corporation" -Oid "2.5.4.3" -Flags $Flags) | Should -Be @("Caf$([char]0xE9) Corporation")
    }
    It "throws when the encoding <Case>" -ForEach @(
        @{ Case = "is cut short"; Change = { Param ($Raw) $Raw[0..($Raw.Length - 2)] } }
        @{ Case = "has data after the name"; Change = { Param ($Raw) $Raw + [Byte[]](0) } }
        @{ Case = "isn't a SEQUENCE"; Change = { Param ($Raw) $Raw[0] = 0x31; $Raw } }
        @{ Case = "has a value whose string type is unknown"; Change = { Param ($Raw) $Raw[$Raw.Length - 4] = 0x04; $Raw } }
        @{ Case = "is empty"; Change = { Param ($Raw) $null = $Raw; [Byte[]]@() } }
        # CN=ab with a NULL after the value, inside the attribute's SEQUENCE, and every length adjusted
        @{ Case = "has an attribute with more than one value"; Change = { Param ($Raw) $null = $Raw; [Byte[]]@(0x30, 0x0F, 0x31, 0x0D, 0x30, 0x0B, 0x06, 0x03, 0x55, 0x04, 0x03, 0x13, 0x02, 0x61, 0x62, 0x05, 0x00) } }
    ) {
        # CN=ab as a PrintableString: the value's tag is the fourth byte from the end
        $Raw = [Byte[]]@(& $Change ([System.Security.Cryptography.X509Certificates.X500DistinguishedName]::new("CN=ab").RawData))
        { & $script:OZOModule { Param ($Raw) Get-OZODistinguishedNameValue -RawData $Raw -Oid "2.5.4.3" } $Raw } | Should -Throw -ExpectedMessage "The name's *"
    }
}
