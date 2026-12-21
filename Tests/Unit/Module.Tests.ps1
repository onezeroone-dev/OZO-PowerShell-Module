BeforeAll {
    # Load the module under test and read its files
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    $script:RepositoryRoot = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..")).ProviderPath
    $script:Psm1Path = Join-Path -Path $script:RepositoryRoot -ChildPath "OZO\OZO.psm1"
    $script:Psd1Path = Join-Path -Path $script:RepositoryRoot -ChildPath "OZO\OZO.psd1"
    $script:Manifest = Import-PowerShellDataFile -LiteralPath $script:Psd1Path
    # The public API: the exported functions and, for each, its parameters as Name:Type:Mandatory:ValueFromPipeline:Position
    # The module is published on the PowerShell Gallery, so none of this may change without an alias or an opt-in switch
    $script:PublicApi = [Ordered]@{
        "Get-OZO64BitPowerShell"     = @()
        "Get-OZO8601Date"            = @("Pretty:SwitchParameter:False:False:-2147483648", "Time:SwitchParameter:False:False:-2147483648")
        "Get-OZOHostname"            = @("FQDN:String:False:True:0")
        "Get-OZONumberIsOdd"         = @("Number:Int32:True:True:0")
        "Get-OZOSecureRandomIndex"   = @("Generator:RandomNumberGenerator:True:False:1", "UpperBound:Int32:True:False:0")
        "Get-OZOUserInteractive"     = @()
        "Get-OZOYesNo"               = @()
        "New-OZOSecurePassword"      = @("AsSecureString:SwitchParameter:False:False:-2147483648", "CharacterCount:Int16:False:False:0", "RequireEachClass:SwitchParameter:False:False:-2147483648", "SpecialsCount:Int16:False:False:1")
        "Send-OZOMail"               = @("AllowCustomCertificateValidation:SwitchParameter:False:False:-2147483648", "Attachments:Array:False:False:6", "Bcc:Array:False:False:2", "Body:String:True:False:5", "BodyAsHtml:SwitchParameter:False:False:-2147483648", "Cc:Array:False:False:1", "Credential:PSCredential:False:False:9", "From:String:True:False:3", "MailServer:String:True:False:7", "Port:Int32:False:False:8", "Subject:String:True:False:4", "To:Array:True:False:0", "UseSsl:SwitchParameter:False:False:-2147483648")
        "Test-OZOLocalAdministrator" = @()
        # Added in 1.10.0
        "ConvertTo-OZOQuotedArgument" = @("Value:String:True:True:0")
        "Get-OZOPropertyValue"        = @("InputObject:Object:True:False:0", "Name:String:True:False:1")
        "Get-OZORelaunchArgument"     = @("BoundParameters:Hashtable:True:False:1", "HostArgument:String[]:False:False:2", "InheritExecutionPolicy:SwitchParameter:False:False:-2147483648", "ScriptPath:String:True:False:0", "SwitchName:String[]:False:False:3", "ValueName:String[]:False:False:4")
        "Invoke-OZO64BitRelaunch"     = @("BoundParameters:Hashtable:True:False:1", "InheritExecutionPolicy:SwitchParameter:False:False:-2147483648", "MarkerName:String:True:False:2", "MessageAction:ScriptBlock:False:False:5", "ScriptPath:String:True:False:0", "SwitchName:String[]:False:False:3", "ValueName:String[]:False:False:4")
        "Invoke-OZOProcess"           = @("Arguments:String:False:False:1", "FilePath:String:True:False:0", "WorkingDirectory:String:False:False:2")
        "Test-OZOProcessScript"       = @("CommandLineArgument:String[]:False:False:1", "ScriptPath:String:True:False:0")
        "Test-OZOWow64Process"        = @()
        "Get-OZODesktopUserSid"       = @()
        "Get-OZOPendingReboot"        = @()
        "Get-OZOUserDownloadsPath"    = @("Sid:String:True:True:0")
        "Resolve-OZOAccountName"      = @("Sid:String:True:True:0")
        "Save-OZODownload"            = @("Activity:String:False:False:2", "AllowCustomCertificateValidation:SwitchParameter:False:False:-2147483648", "ExpectedSha256:String:False:False:-2147483648", "MaximumRedirection:Int32:False:False:-2147483648", "OutFile:String:True:False:1", "ShowProgress:SwitchParameter:False:False:-2147483648", "Uri:String:True:False:0", "UserAgent:String:False:False:-2147483648")
        "Test-OZOMicrosoftSignature"  = @("CommonName:String[]:False:False:1", "Path:String:True:False:0")
        "Test-OZOModuleSignature"     = @("Path:String:True:False:0", "RequiredFile:String[]:False:False:2", "Thumbprint:String[]:True:False:1")
        # Added in 1.11.0
        "Invoke-OZOCapturedProcess"   = @("Arguments:String:False:False:1", "Environment:Hashtable:False:False:3", "FilePath:String:True:False:0", "TimeoutSeconds:Int32:False:False:4", "WorkingDirectory:String:False:False:2")
    }
    $script:CommonParameters = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
}

BeforeDiscovery {
    # The exported functions, for the per-function tests
    $script:ExportedNames = @(
        "Get-OZO64BitPowerShell", "Get-OZO8601Date", "Get-OZOHostname", "Get-OZONumberIsOdd", "Get-OZOSecureRandomIndex",
        "Get-OZOUserInteractive", "Get-OZOYesNo", "New-OZOSecurePassword", "Send-OZOMail", "Test-OZOLocalAdministrator",
        "ConvertTo-OZOQuotedArgument", "Get-OZOPropertyValue", "Get-OZORelaunchArgument", "Invoke-OZO64BitRelaunch", "Invoke-OZOProcess",
        "Test-OZOProcessScript", "Test-OZOWow64Process",
        "Get-OZODesktopUserSid", "Get-OZOPendingReboot", "Get-OZOUserDownloadsPath", "Resolve-OZOAccountName", "Save-OZODownload",
        "Test-OZOMicrosoftSignature", "Test-OZOModuleSignature",
        "Invoke-OZOCapturedProcess"
    )
    # The exported functions whose help once had the "See description." placeholder synopsis (finding C1, fixed in 1.9.0), and the functions added since, which must never have it
    $script:PlaceholderNames = @($script:ExportedNames | Where-Object { $_ -ne "Get-OZOSecureRandomIndex" })
    # The exported functions the README lists; Get-OZOSecureRandomIndex was added in 1.9.0 and has its own test (finding C2)
    $script:ReadmeNames = @($script:ExportedNames | Where-Object { $_ -ne "Get-OZOSecureRandomIndex" })
}

Describe "Module files" {
    It "parses <_> without errors" -ForEach @("OZO.psm1", "OZO.psd1") {
        $Tokens = $null
        $ParseErrors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path -Path $script:RepositoryRoot -ChildPath ("OZO\" + $_)), [ref]$Tokens, [ref]$ParseErrors)
        $ParseErrors | Should -BeNullOrEmpty
    }
    It "keeps <_> as ASCII with CRLF line endings" -ForEach @("OZO.psm1", "OZO.psd1") {
        $Bytes = [System.IO.File]::ReadAllBytes((Join-Path -Path $script:RepositoryRoot -ChildPath ("OZO\" + $_)))
        $Bytes.Length | Should -BeGreaterThan 0
        @($Bytes | Where-Object { $_ -gt 127 }).Count | Should -Be 0
        # Count line feeds with and without a carriage return before them
        $Bare = 0
        $Total = 0
        For ($Index = 0; $Index -lt $Bytes.Length; $Index++) {
            # Determine if the byte is a line feed
            If ($Bytes[$Index] -eq 10) {
                $Total++
                # Determine if no carriage return precedes it
                If ($Index -eq 0 -or $Bytes[$Index - 1] -ne 13) { $Bare++ }
            }
        }
        $Total | Should -BeGreaterThan 0
        # Determine if every line ends in a bare LF and the repository has no .gitattributes; the checkout then follows core.autocrlf, which isn't the code's fault
        If ($Bare -eq $Total -and (Test-Path -LiteralPath (Join-Path -Path $script:RepositoryRoot -ChildPath ".gitattributes")) -eq $false) {
            Set-ItResult -Skipped -Because "the checkout has LF line endings and the repository has no .gitattributes to require CRLF"
            return
        }
        $Bare | Should -Be 0
    }
    It "contains no control characters other than tab, CR and LF in <_>" -ForEach @("OZO.psm1", "OZO.psd1") {
        $Bytes = [System.IO.File]::ReadAllBytes((Join-Path -Path $script:RepositoryRoot -ChildPath ("OZO\" + $_)))
        @($Bytes | Where-Object { $_ -lt 32 -and $_ -notin 9, 10, 13 }).Count | Should -Be 0
    }
}

Describe "Licence notice in the module" {
    It "starts OZO.psm1 with the copyright line and ends the header with the SPDX identifier" {
        $Head = @(Get-Content -LiteralPath $script:Psm1Path -TotalCount 6)
        $Head[0] | Should -BeExactly "# Copyright (C) 2024-2026 Andy Lievertz"
        ($Head -join "`n") | Should -Match "version 3 only \(GPL-3\.0-only\)"
        ($Head -join "`n") | Should -Match "sections 15 and 16"
        $Head[4] | Should -BeExactly "# https://www.gnu.org/licenses/gpl-3.0.html"
        $Head[5] | Should -BeExactly "# SPDX-License-Identifier: GPL-3.0-only"
    }
}

Describe "Module manifest" {
    It "uses OZO.psm1 as the root module" {
        $script:Manifest.RootModule | Should -Be "OZO.psm1"
    }
    It "supports Windows PowerShell 5.1" {
        $script:Manifest.PowerShellVersion | Should -Be "5.1"
    }
    It "has a version that matches the newest CHANGELOG entry" {
        $script:Manifest.ModuleVersion | Should -Match '^\d+\.\d+\.\d+$'
        $Newest = Get-Content -LiteralPath (Join-Path -Path $script:RepositoryRoot -ChildPath "CHANGELOG.md") | Where-Object { $_ -match '^\|\d{4}-' } | Select-Object -First 1
        $Newest | Should -Not -BeNullOrEmpty
        ($Newest -split '\|')[2] | Should -Be $script:Manifest.ModuleVersion
    }
    It "has an explicit FunctionsToExport list with no wildcards" {
        @($script:Manifest.FunctionsToExport).Count | Should -BeGreaterThan 0
        @($script:Manifest.FunctionsToExport | Where-Object { $_ -match '[*?]' }).Count | Should -Be 0
    }
    It "exports no cmdlets, variables or aliases" {
        @($script:Manifest.CmdletsToExport).Count | Should -Be 0
        @($script:Manifest.AliasesToExport).Count | Should -Be 0
        [String]$script:Manifest.VariablesToExport | Should -BeNullOrEmpty
    }
    It "has no required modules" {
        $script:Manifest.ContainsKey("RequiredModules") | Should -BeFalse
    }
    It "declares the Desktop and Core editions, and tags them with Windows for the Gallery" -Tag "S6" {
        @($script:Manifest.CompatiblePSEditions | Sort-Object) | Should -Be @("Core", "Desktop")
        $script:Manifest.PrivateData.PSData.Tags | Should -Contain "Windows"
        $script:Manifest.PrivateData.PSData.Tags | Should -Contain "PSEdition_Desktop"
        $script:Manifest.PrivateData.PSData.Tags | Should -Contain "PSEdition_Core"
    }
    It "has no HelpInfoURI, which Update-Help would fail on" -Tag "S8" {
        $script:Manifest.ContainsKey("HelpInfoURI") | Should -BeFalse
    }
    It "states the copyright and the GPL-3.0-only licence" -Tag "S5" {
        $script:Manifest.Copyright | Should -BeExactly "Copyright (C) 2024-2026 Andy Lievertz. Licensed under the GNU General Public License, version 3 only (GPL-3.0-only)."
        $script:Manifest.PrivateData.PSData.LicenseUri | Should -BeExactly "https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/LICENSE"
    }
    It "ships the unmodified GPL version 3 text as the licence" {
        # SHA-256 of https://www.gnu.org/licenses/gpl-3.0.txt, which has LF line endings; Git checks LICENSE out with CRLF
        $Text = [System.IO.File]::ReadAllText((Join-Path -Path $script:RepositoryRoot -ChildPath "OZO\LICENSE")) -replace "`r`n", "`n"
        $Sha256 = [System.Security.Cryptography.SHA256]::Create()
        Try {
            $Hash = [System.BitConverter]::ToString($Sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Text))) -replace "-", ""
        } Finally {
            $Sha256.Dispose()
        }
        $Hash | Should -Be "3972DC9744F6499F0F9B2DBF76696F2AE7AD8AF9B23DDE66D6AF86C9DFB36986"
    }
    It "ships the licence in the module folder, identical to the repository's, and lists every module file" {
        $Licence = Join-Path -Path $script:RepositoryRoot -ChildPath "OZO\LICENSE"
        Test-Path -LiteralPath $Licence -PathType Leaf | Should -BeTrue
        # Compare text with line endings normalised, because Git may check the two copies out alike either way
        ([System.IO.File]::ReadAllText($Licence) -replace "`r`n", "`n") | Should -BeExactly ([System.IO.File]::ReadAllText((Join-Path -Path $script:RepositoryRoot -ChildPath "LICENSE")) -replace "`r`n", "`n")
        @($script:Manifest.FileList | Sort-Object) | Should -Be @("LICENSE", "OZO.psd1", "OZO.psm1")
        @(Get-ChildItem -LiteralPath (Join-Path -Path $script:RepositoryRoot -ChildPath "OZO") -File | ForEach-Object { $_.Name } | Sort-Object) | Should -Be @("LICENSE", "OZO.psd1", "OZO.psm1")
    }
    It "passes Test-ModuleManifest" {
        { Test-ModuleManifest -Path $script:Psd1Path -ErrorAction Stop } | Should -Not -Throw
    }
}

Describe "Public API" {
    It "exports exactly the published functions, in the manifest, the module and Export-ModuleMember" {
        $Expected = @($script:PublicApi.Keys | Sort-Object)
        @($script:Manifest.FunctionsToExport | Sort-Object) | Should -Be $Expected
        @($script:OZOModule.ExportedFunctions.Keys | Sort-Object) | Should -Be $Expected
        # Read the names passed to Export-ModuleMember from the .psm1's syntax tree
        $Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:Psm1Path, [ref]$null, [ref]$null)
        $ExportCalls = @($Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -eq "Export-ModuleMember" }, $true))
        $ExportCalls.Count | Should -Be 1
        $Names = @($ExportCalls[0].CommandElements | ForEach-Object {
                # Determine if the element is the list of names
                If ($_ -is [System.Management.Automation.Language.ArrayLiteralAst]) { $_.Elements | ForEach-Object { $_.Value } }
            } | Sort-Object)
        $Names | Should -Be $Expected
    }
    It "keeps the parameters of <_>" -ForEach @(
        "Get-OZO64BitPowerShell", "Get-OZO8601Date", "Get-OZOHostname", "Get-OZONumberIsOdd", "Get-OZOSecureRandomIndex",
        "Get-OZOUserInteractive", "Get-OZOYesNo", "New-OZOSecurePassword", "Send-OZOMail", "Test-OZOLocalAdministrator",
        "ConvertTo-OZOQuotedArgument", "Get-OZOPropertyValue", "Get-OZORelaunchArgument", "Invoke-OZO64BitRelaunch", "Invoke-OZOProcess",
        "Test-OZOProcessScript", "Test-OZOWow64Process",
        "Get-OZODesktopUserSid", "Get-OZOPendingReboot", "Get-OZOUserDownloadsPath", "Resolve-OZOAccountName", "Save-OZODownload",
        "Test-OZOMicrosoftSignature", "Test-OZOModuleSignature",
        "Invoke-OZOCapturedProcess"
    ) {
        $Command = Get-Command -Name $_ -Module OZO
        $Actual = @($Command.ParameterSets | ForEach-Object { $_.Parameters } | Where-Object { $script:CommonParameters -notcontains $_.Name } | Sort-Object -Property Name | ForEach-Object {
                "{0}:{1}:{2}:{3}:{4}" -f $_.Name, $_.ParameterType.Name, $_.IsMandatory, $_.ValueFromPipeline, $_.Position
            })
        $Actual | Should -Be $script:PublicApi[$_]
        @($Command.ParameterSets).Count | Should -BeLessOrEqual 1
    }
    It "declares an output type for <_>" -ForEach @(
        "Get-OZO64BitPowerShell", "Get-OZO8601Date", "Get-OZOHostname", "Get-OZONumberIsOdd", "Get-OZOSecureRandomIndex",
        "Get-OZOUserInteractive", "Get-OZOYesNo", "New-OZOSecurePassword", "Send-OZOMail", "Test-OZOLocalAdministrator",
        "ConvertTo-OZOQuotedArgument", "Get-OZOPropertyValue", "Get-OZORelaunchArgument", "Invoke-OZO64BitRelaunch", "Invoke-OZOProcess",
        "Test-OZOProcessScript", "Test-OZOWow64Process",
        "Get-OZODesktopUserSid", "Get-OZOPendingReboot", "Get-OZOUserDownloadsPath", "Resolve-OZOAccountName", "Save-OZODownload",
        "Test-OZOMicrosoftSignature", "Test-OZOModuleSignature",
        "Invoke-OZOCapturedProcess"
    ) {
        @((Get-Command -Name $_ -Module OZO).OutputType).Count | Should -BeGreaterThan 0
    }
    It "keeps <_> without CmdletBinding, so stray arguments stay harmless (D3)" -ForEach @("Get-OZO64BitPowerShell", "Get-OZOUserInteractive", "Get-OZOYesNo", "Test-OZOLocalAdministrator") {
        (Get-Command -Name $_ -Module OZO).CmdletBinding | Should -BeFalse
    }
}

Describe "Comment-based help" {
    It "<_> has a description, an example and a link to its documentation page" -ForEach $script:ExportedNames {
        $Help = Get-Help -Name $_ -Full
        ($Help.Description | Out-String).Trim() | Should -Not -BeNullOrEmpty
        @($Help.Examples.Example).Count | Should -BeGreaterThan 0
        ($Help.relatedLinks | Out-String -Width 4096) | Should -Match ([Regex]::Escape("github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/" + $_ + ".md"))
    }
    It "<_> documents every parameter" -ForEach $script:ExportedNames {
        $Help = Get-Help -Name $_ -Full
        $Names = @((Get-Command -Name $_ -Module OZO).Parameters.Keys | Where-Object { $script:CommonParameters -notcontains $_ })
        ForEach ($Name in $Names) {
            $Entry = @($Help.parameters.parameter | Where-Object { $_.name -eq $Name })
            $Entry.Count | Should -Be 1 -Because "$Name needs a .PARAMETER entry"
            ($Entry[0].description | Out-String).Trim() | Should -Not -BeNullOrEmpty -Because "$Name needs a description"
        }
    }
    It "Get-OZOSecureRandomIndex has a real synopsis" -Tag "S4" {
        (Get-Help -Name "Get-OZOSecureRandomIndex").Synopsis | Should -Match "random"
    }
    It "<_> has a real synopsis, not the 'See description.' placeholder" -ForEach $script:PlaceholderNames -Tag "C1" {
        $Help = Get-Help -Name $_ -Full
        $Help.Synopsis | Should -Not -BeNullOrEmpty
        $Help.Synopsis | Should -Not -Match "See description"
    }
}

Describe "Documentation" {
    It "states the GPL-3.0-only licence, with a link to it, in the README" {
        $Readme = Get-Content -LiteralPath (Join-Path -Path $script:RepositoryRoot -ChildPath "README.md") -Raw
        $Readme | Should -Match "version 3 only \(GPL-3\.0-only\)\]\(LICENSE\)"
        $Readme | Should -Match "sections 15 and 16"
    }
    It "has a documentation page for <_>" -ForEach $script:ExportedNames {
        Test-Path -LiteralPath (Join-Path -Path $script:RepositoryRoot -ChildPath ("Documentation\" + $_ + ".md")) -PathType Leaf | Should -BeTrue
    }
    It "lists <_> in the README" -ForEach $script:ReadmeNames {
        (Get-Content -LiteralPath (Join-Path -Path $script:RepositoryRoot -ChildPath "README.md") -Raw) | Should -Match ([Regex]::Escape("[" + $_ + "](Documentation/" + $_ + ".md)"))
    }
    It "lists Get-OZOSecureRandomIndex in the README" -Tag "C2" {
        (Get-Content -LiteralPath (Join-Path -Path $script:RepositoryRoot -ChildPath "README.md") -Raw) | Should -Match ([Regex]::Escape("[Get-OZOSecureRandomIndex](Documentation/Get-OZOSecureRandomIndex.md)"))
    }
}
