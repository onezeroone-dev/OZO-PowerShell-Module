# Parameters
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'The fake client runs inside the module; one global holds its routes and requests, and one function builds responses; both are removed in AfterAll.')]
Param ()

BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # New-OZOTestResponse function; builds a fake HttpResponseMessage with a status, an optional Location and a body; Broken gives a body stream that fails when read; ContentLength overrides the length the server claims, and NoLength sends none
    $null = New-Item -Path "Function:\global:New-OZOTestResponse" -Force -Value {
        Param ([Int32]$Status, [String]$Location, [String]$Body, [Switch]$Broken, [Int64]$ContentLength = -1, [Switch]$NoLength)
        $Bytes = [System.Text.Encoding]::ASCII.GetBytes([String]$Body)
        $Length = [Nullable[Int64]]$Bytes.Length
        If ($ContentLength -ge 0) { $Length = $ContentLength }
        If ($NoLength -eq $true) { $Length = $null }
        $Content = [PSCustomObject]@{ Headers = [PSCustomObject]@{ ContentLength = $Length } }
        $Content | Add-Member -MemberType NoteProperty -Name Bytes -Value $Bytes
        $Content | Add-Member -MemberType NoteProperty -Name Broken -Value ($Broken -eq $true)
        $Content | Add-Member -MemberType ScriptMethod -Name ReadAsStreamAsync -Value {
            $Stream = New-Object -TypeName System.IO.MemoryStream -ArgumentList (, $this.Bytes)
            # A disposed stream throws ObjectDisposedException when read, as a dropped connection throws mid-download
            If ($this.Broken -eq $true) { $Stream.Dispose() }
            [System.Threading.Tasks.Task]::FromResult([Object]$Stream)
        }
        $LocationUri = $null
        If ([String]::IsNullOrEmpty($Location) -eq $false) { $LocationUri = New-Object -TypeName System.Uri -ArgumentList $Location, ([System.UriKind]::RelativeOrAbsolute) }
        $Response = [PSCustomObject]@{ StatusCode = $Status; Headers = [PSCustomObject]@{ Location = $LocationUri }; Content = $Content }
        $Response | Add-Member -MemberType ScriptMethod -Name EnsureSuccessStatusCode -Value { If ($this.StatusCode -lt 200 -or $this.StatusCode -gt 299) { throw ("HTTP " + $this.StatusCode) }; $this }
        $Response | Add-Member -MemberType ScriptMethod -Name Dispose -Value { $global:OZOTestHttp.Disposed++ }
        $Response
    }
    # The SHA-256 hash of "payload"
    $script:PayloadHash = "239F59ED55E737C77147CF55AD0C1B030B6D7EE748A7426952F9B852D5A935E5"
    $script:ModuleVersion = [String]$script:OZOModule.Version
}

AfterAll {
    Remove-Item -Path "Function:\global:New-OZOTestResponse" -ErrorAction SilentlyContinue
    Remove-Variable -Name OZOTestHttp -Scope Global -ErrorAction SilentlyContinue
}

Describe "Save-OZODownload" {
    BeforeEach {
        # Routes: URI to response; every request, the user agent and each disposal are recorded
        $global:OZOTestHttp = @{ Routes = @{}; Requested = [System.Collections.Generic.List[String]]::new(); UserAgent = $null; Disposed = 0; ClientDisposed = $false }
        Mock -ModuleName OZO -CommandName New-OZODownloadClient -MockWith {
            $global:OZOTestHttp.UserAgent = $PesterBoundParameters.UserAgent
            $Client = [PSCustomObject]@{}
            $Client | Add-Member -MemberType ScriptMethod -Name GetAsync -Value {
                Param ($RequestUri, $Option)
                $null = $Option
                [String]$Key = ([Uri]$RequestUri).AbsoluteUri
                $global:OZOTestHttp.Requested.Add($Key)
                If ($global:OZOTestHttp.Routes.ContainsKey($Key) -eq $false) { throw ("No fake route for " + $Key) }
                [System.Threading.Tasks.Task]::FromResult([Object]$global:OZOTestHttp.Routes[$Key])
            }
            $Client | Add-Member -MemberType ScriptMethod -Name Dispose -Value { $global:OZOTestHttp.ClientDisposed = $true }
            $Client
        }
        $script:OutFile = Join-Path -Path $TestDrive -ChildPath ([Guid]::NewGuid().Guid + ".partial")
    }
    It "follows https redirects, absolute and relative, and saves the final body" {
        $global:OZOTestHttp.Routes["https://a.invalid/start"] = New-OZOTestResponse -Status 302 -Location "https://b.invalid/next"
        $global:OZOTestHttp.Routes["https://b.invalid/next"] = New-OZOTestResponse -Status 301 -Location "/final"
        $global:OZOTestHttp.Routes["https://b.invalid/final"] = New-OZOTestResponse -Status 200 -Body "payload"
        $Output = @(Save-OZODownload -Uri "https://a.invalid/start" -OutFile $script:OutFile)
        $Output.Count | Should -Be 0
        [System.IO.File]::ReadAllText($script:OutFile) | Should -BeExactly "payload"
        @($global:OZOTestHttp.Requested) | Should -Be @("https://a.invalid/start", "https://b.invalid/next", "https://b.invalid/final")
    }
    It "follows each redirect status: <_>" -ForEach @(301, 302, 303, 307, 308) {
        $global:OZOTestHttp.Routes["https://a.invalid/start"] = New-OZOTestResponse -Status $_ -Location "https://a.invalid/final"
        $global:OZOTestHttp.Routes["https://a.invalid/final"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload -Uri "https://a.invalid/start" -OutFile $script:OutFile
        [System.IO.File]::ReadAllText($script:OutFile) | Should -BeExactly "payload"
    }
    It "takes Uri, OutFile and Activity by position, as Save-OZOLabDownload did" {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload "https://a.invalid/file" $script:OutFile "Downloading file"
        [System.IO.File]::ReadAllText($script:OutFile) | Should -BeExactly "payload"
    }
    It "regression: refuses a redirect to <Case>, without requesting it, and writes no file" -ForEach @(
        @{ Case = "http"; Location = "http://b.invalid/iso" }
        @{ Case = "ftp"; Location = "ftp://b.invalid/iso" }
        @{ Case = "a file path"; Location = "file:///C:/Windows/win.ini" }
    ) {
        $global:OZOTestHttp.Routes["https://a.invalid/start"] = New-OZOTestResponse -Status 302 -Location $Location
        $global:OZOTestHttp.Routes[([Uri]$Location).AbsoluteUri] = New-OZOTestResponse -Status 200 -Body "tampered"
        { Save-OZODownload -Uri "https://a.invalid/start" -OutFile $script:OutFile } | Should -Throw -ExpectedMessage ("*Refusing to download from '" + $Location + "', because it isn't an https address.*")
        @($global:OZOTestHttp.Requested) | Should -Be @("https://a.invalid/start")
        Test-Path -LiteralPath $script:OutFile | Should -BeFalse
    }
    It "refuses a first address that is <Case>, without a request" -ForEach @(
        @{ Case = "http"; Uri = "http://a.invalid/start" }
        @{ Case = "relative"; Uri = "files/start" }
        @{ Case = "a local path"; Uri = "C:\Windows\win.ini" }
    ) {
        { Save-OZODownload -Uri $Uri -OutFile $script:OutFile } | Should -Throw -ExpectedMessage ("*Refusing to download from '" + $Uri + "', because it isn't an https address.*")
        $global:OZOTestHttp.Requested.Count | Should -Be 0
        Test-Path -LiteralPath $script:OutFile | Should -BeFalse
    }
    It "follows at most <Limit> redirects and makes <Requests> requests" -ForEach @(
        @{ Limit = $null; Requests = 11 }
        @{ Limit = 0; Requests = 1 }
        @{ Limit = 2; Requests = 3 }
    ) {
        $global:OZOTestHttp.Routes["https://a.invalid/loop"] = New-OZOTestResponse -Status 307 -Location "https://a.invalid/loop"
        $Parameters = @{ Uri = "https://a.invalid/loop"; OutFile = $script:OutFile }
        If ($null -ne $Limit) { $Parameters.MaximumRedirection = $Limit }
        { Save-OZODownload @Parameters } | Should -Throw -ExpectedMessage "*Too many redirects*"
        $global:OZOTestHttp.Requested.Count | Should -Be $Requests
    }
    It "downloads with no redirects at all when -MaximumRedirection is 0 and none is needed" {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -MaximumRedirection 0
        [System.IO.File]::ReadAllText($script:OutFile) | Should -BeExactly "payload"
    }
    It "refuses -MaximumRedirection <_>" -ForEach @(-1, 101) {
        { Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -MaximumRedirection $_ } | Should -Throw -ErrorId "ParameterArgumentValidationError*"
    }
    It "throws on an HTTP error at the end of the redirects, and writes no file" {
        $global:OZOTestHttp.Routes["https://a.invalid/start"] = New-OZOTestResponse -Status 302 -Location "https://a.invalid/gone"
        $global:OZOTestHttp.Routes["https://a.invalid/gone"] = New-OZOTestResponse -Status 404
        { Save-OZODownload -Uri "https://a.invalid/start" -OutFile $script:OutFile } | Should -Throw -ExpectedMessage "*HTTP 404*"
        Test-Path -LiteralPath $script:OutFile | Should -BeFalse
    }
    It "treats a redirect status with no location as the response, and throws" {
        $global:OZOTestHttp.Routes["https://a.invalid/start"] = New-OZOTestResponse -Status 302
        { Save-OZODownload -Uri "https://a.invalid/start" -OutFile $script:OutFile } | Should -Throw -ExpectedMessage "*HTTP 302*"
    }
    It "replaces a file already at OutFile" {
        Set-Content -LiteralPath $script:OutFile -Value "old content that is longer than the payload"
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile
        [System.IO.File]::ReadAllText($script:OutFile) | Should -BeExactly "payload"
    }
    It "deletes the incomplete file when the download fails part way, and throws" {
        Set-Content -LiteralPath $script:OutFile -Value "old"
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload" -Broken
        { Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile } | Should -Throw
        Test-Path -LiteralPath $script:OutFile | Should -BeFalse
    }
    It "regression: deletes the file and throws when fewer bytes arrive than the server's length, though the stream ended without an error" {
        Set-Content -LiteralPath $script:OutFile -Value "old"
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "pay" -ContentLength 7
        { Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile } | Should -Throw -ExpectedMessage "The download from 'https://a.invalid/file' ended after 3 of 7 bytes."
        Test-Path -LiteralPath $script:OutFile | Should -BeFalse
    }
    It "regression: deletes the file and throws when more bytes arrive than the server's length" {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload" -ContentLength 3
        { Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile } | Should -Throw -ExpectedMessage "The download from 'https://a.invalid/file' ended after 7 of 3 bytes."
        Test-Path -LiteralPath $script:OutFile | Should -BeFalse
    }
    It "keeps whatever arrives when the server sends no length" {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload" -NoLength
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile
        [System.IO.File]::ReadAllText($script:OutFile) | Should -BeExactly "payload"
    }
    It "keeps an empty download whose length is 0" {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body ""
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile
        (Get-Item -LiteralPath $script:OutFile).Length | Should -Be 0
    }
    Context "when the session has its own certificate validation callback" {
        BeforeEach {
            [System.Net.ServicePointManager]::ServerCertificateValidationCallback = { $true }
            $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        }
        AfterEach {
            [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $null
        }
        It "regression: in Windows PowerShell, refuses before connecting, and writes no file" {
            # Determine if this is PowerShell 7, whose HttpClient ignores the callback
            If ($PSVersionTable.PSEdition -eq "Core") { Set-ItResult -Skipped -Because "PowerShell 7 ignores ServerCertificateValidationCallback, so this applies only to Windows PowerShell" }
            { Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile } | Should -Throw -ExceptionType ([System.InvalidOperationException]) -ExpectedMessage "Save-OZODownload won't download while *-AllowCustomCertificateValidation*"
            Should -Invoke -ModuleName OZO -CommandName New-OZODownloadClient -Times 0 -Exactly
            Test-Path -LiteralPath $script:OutFile | Should -BeFalse
        }
        It "in Windows PowerShell, downloads with -AllowCustomCertificateValidation, and warns" {
            # Determine if this is PowerShell 7, whose HttpClient ignores the callback
            If ($PSVersionTable.PSEdition -eq "Core") { Set-ItResult -Skipped -Because "PowerShell 7 ignores ServerCertificateValidationCallback, so this applies only to Windows PowerShell" }
            Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -AllowCustomCertificateValidation -WarningVariable Warnings -WarningAction SilentlyContinue
            [System.IO.File]::ReadAllText($script:OutFile) | Should -BeExactly "payload"
            @($Warnings).Count | Should -Be 1
            [String]$Warnings[0] | Should -BeLike "*ServerCertificateValidationCallback*"
        }
        It "in PowerShell 7, whose HttpClient ignores the callback, downloads without a warning" {
            # Determine if this is Windows PowerShell, which honours the callback
            If ($PSVersionTable.PSEdition -ne "Core") { Set-ItResult -Skipped -Because "this checks PowerShell 7, and Windows PowerShell honours ServerCertificateValidationCallback" }
            Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -WarningVariable Warnings
            [System.IO.File]::ReadAllText($script:OutFile) | Should -BeExactly "payload"
            @($Warnings).Count | Should -Be 0
        }
    }
    It "resolves a relative OutFile from the PowerShell location, not the process's folder" {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Push-Location -LiteralPath $TestDrive
        Try {
            Save-OZODownload -Uri "https://a.invalid/file" -OutFile "relative.bin"
        } Finally {
            Pop-Location
        }
        [System.IO.File]::ReadAllText((Join-Path -Path $TestDrive -ChildPath "relative.bin")) | Should -BeExactly "payload"
    }
    It "refuses an OutFile that isn't in the file system, before any request" {
        { Save-OZODownload -Uri "https://a.invalid/file" -OutFile "HKCU:\Software\OZO-Test" } | Should -Throw -ExceptionType ([System.ArgumentException]) -ExpectedMessage "*isn't a file system path*"
        Should -Invoke -ModuleName OZO -CommandName New-OZODownloadClient -Times 0 -Exactly
    }
    It "sends a generic user agent by default, naming the module and its version and no person or computer" {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile
        $global:OZOTestHttp.UserAgent | Should -BeExactly ("OZO-PowerShell-Module/" + $script:ModuleVersion)
        $global:OZOTestHttp.UserAgent | Should -Not -Match ([Regex]::Escape($env:USERNAME))
        $global:OZOTestHttp.UserAgent | Should -Not -Match ([Regex]::Escape($env:COMPUTERNAME))
    }
    It "sends the user agent given with -UserAgent" {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -UserAgent "ozo-lab-implement-prerequisites/1.0.0"
        $global:OZOTestHttp.UserAgent | Should -BeExactly "ozo-lab-implement-prerequisites/1.0.0"
    }
    It "keeps the file when its SHA-256 hash matches, in <Case>" -ForEach @(
        @{ Case = "upper case"; Hash = "239F59ED55E737C77147CF55AD0C1B030B6D7EE748A7426952F9B852D5A935E5" }
        @{ Case = "lower case"; Hash = "239f59ed55e737c77147cf55ad0c1b030b6d7ee748a7426952f9b852d5a935e5" }
    ) {
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -ExpectedSha256 $Hash
        (Get-FileHash -LiteralPath $script:OutFile -Algorithm SHA256).Hash | Should -BeExactly $script:PayloadHash
    }
    It "deletes the file and throws, naming both hashes, when the SHA-256 hash doesn't match" {
        $Wrong = "0" * 64
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        { Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -ExpectedSha256 $Wrong } | Should -Throw -ExpectedMessage ("The SHA-256 hash of the download from 'https://a.invalid/file' is " + $script:PayloadHash + ", not " + $Wrong + ".")
        Test-Path -LiteralPath $script:OutFile | Should -BeFalse
    }
    It "refuses an -ExpectedSha256 that isn't 64 hexadecimal characters: <Case>" -ForEach @(
        @{ Case = "too short"; Hash = "0" * 63 }
        @{ Case = "not hexadecimal"; Hash = "G" * 64 }
        @{ Case = "a trailing line feed"; Hash = ("0" * 64) + "`n" }
    ) {
        { Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -ExpectedSha256 $Hash } | Should -Throw -ErrorId "ParameterArgumentValidationError*"
    }
    It "releases the responses and the client, on success and on failure" {
        $global:OZOTestHttp.Routes["https://a.invalid/start"] = New-OZOTestResponse -Status 302 -Location "https://a.invalid/file"
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload -Uri "https://a.invalid/start" -OutFile $script:OutFile
        $global:OZOTestHttp.Disposed | Should -Be 2
        $global:OZOTestHttp.ClientDisposed | Should -BeTrue
        $global:OZOTestHttp.ClientDisposed = $false
        { Save-OZODownload -Uri "https://a.invalid/missing" -OutFile $script:OutFile } | Should -Throw
        $global:OZOTestHttp.ClientDisposed | Should -BeTrue
    }
    It "shows progress only with -ShowProgress" {
        Mock -ModuleName OZO -CommandName Write-Progress -MockWith { }
        $global:OZOTestHttp.Routes["https://a.invalid/file"] = New-OZOTestResponse -Status 200 -Body "payload"
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile
        Should -Invoke -ModuleName OZO -CommandName Write-Progress -Times 0 -Exactly
        Save-OZODownload -Uri "https://a.invalid/file" -OutFile $script:OutFile -ShowProgress -Activity "Downloading x.iso"
        Should -Invoke -ModuleName OZO -CommandName Write-Progress -ParameterFilter { $PesterBoundParameters.Activity -eq "Downloading x.iso" -and $PesterBoundParameters.Completed -eq $true } -Times 1 -Exactly
    }
}

Describe "Copy-OZODownloadStream" {
    BeforeAll {
        # 3 MB of data, copied in 1 MB blocks
        $script:Data = New-Object -TypeName Byte[] -ArgumentList (3MB + 5)
        (New-Object -TypeName System.Random -ArgumentList 42).NextBytes($script:Data)
    }
    It "copies every byte, returns the count, and hashes what it copied" {
        $Path = Join-Path -Path $TestDrive -ChildPath "copy.bin"
        $Result = & $script:OZOModule {
            Param ($Data, $Path)
            $In = New-Object -TypeName System.IO.MemoryStream -ArgumentList (, $Data)
            $Out = [System.IO.File]::Create($Path)
            $Hasher = [System.Security.Cryptography.SHA256]::Create()
            Try {
                $Count = Copy-OZODownloadStream -InputStream $In -OutputStream $Out -Length $Data.Length -Hasher $Hasher
                [PSCustomObject]@{ Count = $Count; Hash = ([System.BitConverter]::ToString($Hasher.Hash) -replace '-', '') }
            } Finally {
                $Out.Dispose()
                $Hasher.Dispose()
            }
        } $script:Data $Path
        $Result.Count | Should -Be $script:Data.Length
        $Result.Hash | Should -BeExactly (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
        [System.IO.File]::ReadAllBytes($Path).Length | Should -Be $script:Data.Length
    }
    It "updates the progress bar at most twice a second, and completes it" {
        Mock -ModuleName OZO -CommandName Write-Progress -MockWith { }
        $null = & $script:OZOModule {
            Param ($Data)
            Copy-OZODownloadStream -InputStream (New-Object -TypeName System.IO.MemoryStream -ArgumentList (, $Data)) -OutputStream (New-Object -TypeName System.IO.MemoryStream) -Length $Data.Length -ShowProgress
        } $script:Data
        # Four blocks copied well within half a second: one update and the completion
        Should -Invoke -ModuleName OZO -CommandName Write-Progress -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.Completed -ne $true -and $PesterBoundParameters.PercentComplete -ge 0 }
        Should -Invoke -ModuleName OZO -CommandName Write-Progress -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.Completed -eq $true }
    }
    It "shows the bytes so far when the length isn't known" {
        Mock -ModuleName OZO -CommandName Write-Progress -MockWith { }
        $null = & $script:OZOModule {
            Param ($Data)
            Copy-OZODownloadStream -InputStream (New-Object -TypeName System.IO.MemoryStream -ArgumentList (, $Data)) -OutputStream (New-Object -TypeName System.IO.MemoryStream) -ShowProgress
        } $script:Data
        Should -Invoke -ModuleName OZO -CommandName Write-Progress -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.ContainsKey("PercentComplete") -eq $false -and $PesterBoundParameters.Status -like "* MB" }
    }
}

Describe "New-OZODownloadClient" {
    It "regression: turns off the handler's automatic redirects, so Save-OZODownload checks every hop" {
        # Read the handler through reflection, because HttpClient doesn't expose it; the field is _handler in .NET and handler in .NET Framework
        $Client = & $script:OZOModule { New-OZODownloadClient -UserAgent "Test/1.0" }
        Try {
            $Field = [System.Net.Http.HttpMessageInvoker].GetField("_handler", [System.Reflection.BindingFlags]"NonPublic,Instance")
            If ($null -eq $Field) { $Field = [System.Net.Http.HttpMessageInvoker].GetField("handler", [System.Reflection.BindingFlags]"NonPublic,Instance") }
            $Field | Should -Not -BeNullOrEmpty -Because "the test reads the handler through HttpMessageInvoker's private field"
            $Field.GetValue($Client).AllowAutoRedirect | Should -BeFalse
        } Finally {
            $Client.Dispose()
        }
    }
    It "creates a real client with no timeout and the user agent given" {
        $Client = & $script:OZOModule { New-OZODownloadClient -UserAgent "OZO-PowerShell-Module/1.10.0" }
        Try {
            $Client.GetType().FullName | Should -Be "System.Net.Http.HttpClient"
            $Client.Timeout | Should -Be ([System.Threading.Timeout]::InfiniteTimeSpan)
            $Client.DefaultRequestHeaders.UserAgent.ToString() | Should -BeExactly "OZO-PowerShell-Module/1.10.0"
        } Finally {
            $Client.Dispose()
        }
    }
    It "throws an ArgumentException for a user agent that isn't a valid header" {
        { & $script:OZOModule { New-OZODownloadClient -UserAgent "not a (valid" } } | Should -Throw -ExceptionType ([System.ArgumentException]) -ExpectedMessage "*isn't a valid User-Agent header*"
    }
}
