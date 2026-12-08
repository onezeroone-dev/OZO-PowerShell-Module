BeforeAll {
    # Load the module under test and the fake SMTP client
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
    # Safety: every test uses a server in the reserved .invalid domain (RFC 2606), which never resolves, so even if the
    # SmtpClient mock failed to apply, no message could be delivered anywhere
    $script:Server = "smtp.ozo-test.invalid"
    # The arguments every test starts from
    $script:BaseArguments = @{
        To         = @("to@example.com")
        From       = "from@example.com"
        Subject    = "OZO test"
        Body       = "This message is never sent."
        MailServer = $script:Server
    }
}

Describe "Send-OZOMail" {
    BeforeAll {
        # Start every test with no session-wide certificate callback, and put back whatever the session had afterwards
        $script:SavedCallback = [System.Net.ServicePointManager]::ServerCertificateValidationCallback
        [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $null
    }
    AfterAll {
        [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $script:SavedCallback
    }
    BeforeEach {
        # The failure the next fake client simulates, and the clients created
        $script:SmtpFailure = "None"
        $script:Clients = [System.Collections.Generic.List[Object]]::new()
        # The reachability check (a private TCP probe) succeeds unless a test says otherwise
        Mock -CommandName Test-OZOTcpPort -ModuleName OZO -MockWith { $true }
        # Pass every other New-Object call (the message and its attachments) to the real cmdlet; Pester 6 has no implicit fall-through
        Mock -CommandName New-Object -ModuleName OZO -MockWith { Microsoft.PowerShell.Utility\New-Object @PesterBoundParameters }
        # Replace the SMTP client with a fake that records the message and never connects
        Mock -CommandName New-Object -ModuleName OZO -ParameterFilter { $TypeName -match '(^|\.)SmtpClient$' } -MockWith {
            $Client = New-OZOFakeSmtpClient -HostName $ArgumentList[0] -Port $ArgumentList[1] -Failure $script:SmtpFailure
            $script:Clients.Add($Client)
            $Client
        }
    }

    Context "when the server is unreachable" {
        BeforeEach {
            Mock -CommandName Test-OZOTcpPort -ModuleName OZO -MockWith { $false }
        }
        It "returns False, writes a ConnectionError and creates no SMTP client" {
            $Errors = $null
            $Result = @(Send-OZOMail @script:BaseArguments -ErrorAction SilentlyContinue -ErrorVariable Errors)
            $Result.Count | Should -Be 1
            $Result[0] | Should -BeOfType [Boolean]
            $Result[0] | Should -BeFalse
            @($Errors).Count | Should -Be 1
            $Errors[0].CategoryInfo.Category | Should -Be ([System.Management.Automation.ErrorCategory]::ConnectionError)
            $Errors[0].TargetObject | Should -Be $script:Server
            Should -Invoke -CommandName New-Object -ModuleName OZO -Times 0 -Exactly -ParameterFilter { $TypeName -match 'SmtpClient' }
        }
        It "throws when the caller sets -ErrorAction Stop" {
            { Send-OZOMail @script:BaseArguments -ErrorAction Stop } | Should -Throw "*Unable to connect*"
        }
    }

    Context "when the server is reachable" {
        It "checks the server on port 25" {
            $null = Send-OZOMail @script:BaseArguments
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 1 -Exactly -ParameterFilter { $ComputerName -eq $script:Server -and $Port -eq 25 }
        }
        It "sends one message through a client for the server on port 25, returns True once and disposes of the client" {
            $Result = @(Send-OZOMail @script:BaseArguments)
            $Result.Count | Should -Be 1
            $Result[0] | Should -BeOfType [Boolean]
            $Result[0] | Should -BeTrue
            $script:Clients.Count | Should -Be 1
            $script:Clients[0].HostName | Should -Be $script:Server
            $script:Clients[0].Port | Should -Be 25
            $script:Clients[0].Sent.Count | Should -Be 1
            $script:Clients[0].Disposed | Should -BeTrue
        }
        It "sets the sender, subject and body" {
            $null = Send-OZOMail @script:BaseArguments
            $Sent = $script:Clients[0].Sent[0]
            $Sent.From | Should -Be "from@example.com"
            $Sent.Subject | Should -BeExactly "OZO test"
            $Sent.Body | Should -BeExactly "This message is never sent."
        }
        It "adds every To, Cc and Bcc recipient from arrays" {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.To = @("a@example.com", "b@example.com")
            $Arguments.Cc = @("c@example.com", "d@example.com")
            $Arguments.Bcc = @("e@example.com")
            $null = Send-OZOMail @Arguments
            $Sent = $script:Clients[0].Sent[0]
            $Sent.To | Should -Be @("a@example.com", "b@example.com")
            $Sent.Cc | Should -Be @("c@example.com", "d@example.com")
            $Sent.Bcc | Should -Be @("e@example.com")
        }
        It "accepts a comma-separated list in a single string" {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.To = "a@example.com, b@example.com"
            $Arguments.Cc = "c@example.com,d@example.com"
            $null = Send-OZOMail @Arguments
            $script:Clients[0].Sent[0].To | Should -Be @("a@example.com", "b@example.com")
            $script:Clients[0].Sent[0].Cc | Should -Be @("c@example.com", "d@example.com")
        }
        It "accepts display names in 'Name <address>' form" {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.To = "OZO Info <info@example.com>"
            $Arguments.From = "One Zero One Noreply <noreply@example.com>"
            $null = Send-OZOMail @Arguments
            $Sent = $script:Clients[0].Sent[0]
            $Sent.To | Should -Be @("info@example.com")
            $Sent.ToDisplay | Should -Be @("OZO Info")
            $Sent.From | Should -Be "noreply@example.com"
            $Sent.FromDisplay | Should -Be "One Zero One Noreply"
        }
        It "sends with no Cc or Bcc when they are omitted" {
            $null = Send-OZOMail @script:BaseArguments
            @($script:Clients[0].Sent[0].Cc).Count | Should -Be 0
            @($script:Clients[0].Sent[0].Bcc).Count | Should -Be 0
        }
    }

    Context "attachments" {
        BeforeEach {
            $script:FileA = Join-Path -Path $TestDrive -ChildPath "report.txt"
            $script:FileB = Join-Path -Path $TestDrive -ChildPath "data [1].csv"
            Set-Content -LiteralPath $script:FileA -Value "report"
            Set-Content -LiteralPath $script:FileB -Value "data"
        }
        It "attaches each file, including a name with brackets, and releases the files afterwards" {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.Attachments = @($script:FileA, $script:FileB)
            Send-OZOMail @Arguments | Should -BeTrue
            $script:Clients[0].Sent[0].Attachments | Should -Be @("report.txt", "data [1].csv")
            # The message's disposal closes the attachment streams; a leaked handle would make this removal fail on Windows
            { Remove-Item -LiteralPath $script:FileA, $script:FileB -ErrorAction Stop } | Should -Not -Throw
        }
        It "resolves a relative path against the PowerShell location, not the process directory" {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.Attachments = @(".\report.txt")
            Push-Location -LiteralPath $TestDrive
            Try {
                Send-OZOMail @Arguments | Should -BeTrue
            } Finally {
                Pop-Location
            }
            $script:Clients[0].Sent[0].Attachments | Should -Be @("report.txt")
        }
        It "returns False, writes an ObjectNotFound error and sends nothing when a file is missing" {
            $Missing = Join-Path -Path $TestDrive -ChildPath "missing.txt"
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.Attachments = @($script:FileA, $Missing)
            $Errors = $null
            $Result = @(Send-OZOMail @Arguments -ErrorAction SilentlyContinue -ErrorVariable Errors)
            $Result | Should -Be @($false)
            @($Errors).Count | Should -Be 1
            $Errors[0].CategoryInfo.Category | Should -Be ([System.Management.Automation.ErrorCategory]::ObjectNotFound)
            $Errors[0].TargetObject | Should -Be $Missing
            $script:Clients.Count | Should -Be 0
            # The message holding the first attachment was still disposed of
            { Remove-Item -LiteralPath $script:FileA -ErrorAction Stop } | Should -Not -Throw
        }
        It "treats a folder as a missing file" {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.Attachments = @($TestDrive)
            Send-OZOMail @Arguments -ErrorAction SilentlyContinue | Should -BeFalse
            $script:Clients.Count | Should -Be 0
        }
    }

    Context "invalid addresses" {
        It "throws, and creates no SMTP client, for an invalid <Field> address" -ForEach @(
            @{ Field = "To"; Value = "not an address" }
            @{ Field = "Cc"; Value = "not an address" }
            @{ Field = "Bcc"; Value = "not an address" }
            @{ Field = "From"; Value = "not an address" }
        ) {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments[$Field] = $Value
            { Send-OZOMail @Arguments } | Should -Throw
            $script:Clients.Count | Should -Be 0
        }
    }

    Context "when sending fails" {
        It "returns False and writes the error for a <Failure> failure, and disposes of the client" -ForEach @(
            @{ Failure = "Smtp"; ExceptionType = [System.Net.Mail.SmtpException] }
            @{ Failure = "InvalidOperation"; ExceptionType = [System.InvalidOperationException] }
            # An untrusted certificate during STARTTLS: SmtpClient throws AuthenticationException on 5.1 and 7 (found by the live test against the relay's port 2526, 2026-12-08)
            @{ Failure = "Authentication"; ExceptionType = [System.Security.Authentication.AuthenticationException] }
        ) {
            $script:SmtpFailure = $Failure
            $Errors = $null
            $Result = @(Send-OZOMail @script:BaseArguments -ErrorAction SilentlyContinue -ErrorVariable Errors)
            $Result | Should -Be @($false)
            # -ErrorVariable also collects the exception the function caught, as PowerShell does for any handled exception in an advanced function, so the rewritten error is the last of two
            @($Errors).Count | Should -Be 2
            $Errors[-1].Exception | Should -BeOfType $ExceptionType
            $script:Clients[0].Disposed | Should -BeTrue
        }
        It "lets any other exception through as a terminating error, and still disposes of the client" {
            $script:SmtpFailure = "IO"
            { Send-OZOMail @script:BaseArguments } | Should -Throw -ExceptionType ([System.IO.IOException])
            $script:Clients[0].Disposed | Should -BeTrue
        }
    }

    Context "parameter validation" {
        It "rejects an empty <Field> before checking the server" -ForEach @(
            @{ Field = "From" }
            @{ Field = "Subject" }
            @{ Field = "Body" }
            @{ Field = "MailServer" }
        ) {
            $Arguments = $script:BaseArguments.Clone()
            # A missing mandatory parameter would prompt in an interactive session; an empty string is rejected without one
            $Arguments[$Field] = ""
            { Send-OZOMail @Arguments } | Should -Throw
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 0 -Exactly
        }
        It "rejects an empty To list before checking the server" {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.To = @()
            { Send-OZOMail @Arguments } | Should -Throw
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 0 -Exactly
        }
    }
    Context "opt-in port, STARTTLS, credential and HTML body" {
        BeforeAll {
            # A credential whose password is a unique marker, so any leak of it into output can be found
            $script:Secret = "OZO-SECRET-" + [Guid]::NewGuid().ToString("N")
            $SecurePassword = [System.Security.SecureString]::new()
            ForEach ($Character in $script:Secret.ToCharArray()) { $SecurePassword.AppendChar($Character) }
            $script:Credential = [PSCredential]::new("ozo-user", $SecurePassword)
        }
        It "uses port 25, no STARTTLS, no credential and a plain-text body by default" {
            Send-OZOMail @script:BaseArguments | Should -BeTrue
            $script:Clients[0].Port | Should -Be 25
            $script:Clients[0].EnableSsl | Should -BeFalse
            $script:Clients[0].Credentials | Should -BeNullOrEmpty
            $script:Clients[0].Sent[0].IsBodyHtml | Should -BeFalse
        }
        It "checks and uses the port given with -Port" {
            Send-OZOMail @script:BaseArguments -Port 587 | Should -BeTrue
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 1 -Exactly -ParameterFilter { $ComputerName -eq $script:Server -and $Port -eq 587 }
            $script:Clients[0].Port | Should -Be 587
        }
        It "rejects the port <BadPort>" -ForEach @(@{ BadPort = 0 }, @{ BadPort = 65536 }) {
            { Send-OZOMail @script:BaseArguments -Port $BadPort } | Should -Throw
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 0 -Exactly
        }
        It "turns on STARTTLS before sending with -UseSsl" {
            Send-OZOMail @script:BaseArguments -Port 587 -UseSsl | Should -BeTrue
            $script:Clients[0].EnableSsl | Should -BeTrue
            # EnableSsl was already set when Send ran
            $script:Clients[0].Sent[0].EnableSsl | Should -BeTrue
        }
        It "returns False, sending nothing further, when STARTTLS fails" {
            # SmtpClient reports a server without STARTTLS as an SmtpException from Send; an untrusted certificate surfaces as an AuthenticationException instead, covered under "when sending fails"
            $script:SmtpFailure = "Smtp"
            Send-OZOMail @script:BaseArguments -UseSsl -ErrorAction SilentlyContinue | Should -BeFalse
            $script:Clients[0].Disposed | Should -BeTrue
        }
        It "warns that port 465 expects implicit TLS, which isn't supported" {
            $Warnings = $null
            $null = Send-OZOMail @script:BaseArguments -Port 465 -UseSsl -WarningVariable Warnings -WarningAction SilentlyContinue
            @($Warnings).Count | Should -Be 1
            [String]$Warnings[0] | Should -Match "implicit TLS"
        }
        It "doesn't warn about port 465 without -UseSsl" {
            $Warnings = $null
            $null = Send-OZOMail @script:BaseArguments -Port 465 -WarningVariable Warnings -WarningAction SilentlyContinue
            @($Warnings).Count | Should -Be 0
        }
        It "hands the credential to the client with -UseSsl" {
            Send-OZOMail @script:BaseArguments -Port 587 -UseSsl -Credential $script:Credential | Should -BeTrue
            $Network = $script:Clients[0].Credentials
            $Network | Should -BeOfType [System.Net.NetworkCredential]
            $Network.UserName | Should -BeExactly "ozo-user"
            $Network.Password | Should -BeExactly $script:Secret
        }
        It "refuses a credential without -UseSsl, before connecting, without naming the password" {
            $Thrown = $null
            Try { $null = Send-OZOMail @script:BaseArguments -Credential $script:Credential } Catch { $Thrown = $_ }
            $Thrown | Should -Not -BeNullOrEmpty
            $Thrown.Exception | Should -BeOfType [System.ArgumentException]
            $Thrown.Exception.ParamName | Should -Be "Credential"
            ($Thrown | Out-String) | Should -Not -Match ([Regex]::Escape($script:Secret))
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 0 -Exactly
            $script:Clients.Count | Should -Be 0
        }
        It "rejects a null credential before connecting, with the parameter-validation error ID (<Ssl>)" -ForEach @(@{ Ssl = $true }, @{ Ssl = $false }) {
            # Calling with $null in this process is safe only if the declaration can't make PowerShell prompt; fail first if it could, rather than prompt or hang
            $Parameter = (Get-Command -Name Send-OZOMail -Module OZO).Parameters["Credential"]
            @($Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateNotNullAttribute] -or $_ -is [System.Management.Automation.ValidateNotNullOrEmptyAttribute] -or ($_ -is [System.Management.Automation.ParameterAttribute] -and $_.Mandatory) }).Count | Should -Be 0 -Because "a null credential would open a prompt in this process"
            $Thrown = $null
            Try { $null = Send-OZOMail @script:BaseArguments -UseSsl:$Ssl -Credential $null } Catch { $Thrown = $_ }
            $Thrown | Should -Not -BeNullOrEmpty
            $Thrown.FullyQualifiedErrorId | Should -BeExactly "ParameterArgumentValidationError,Send-OZOMail"
            $Thrown.CategoryInfo.Category | Should -Be ([System.Management.Automation.ErrorCategory]::InvalidData)
            $Thrown.Exception | Should -BeOfType [System.Management.Automation.ParameterBindingException]
            $Thrown.Exception.Message | Should -Match "parameter 'Credential'\. The argument is null\."
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 0 -Exactly
            $script:Clients.Count | Should -Be 0
        }
        It "rejects [PSCredential]::Empty before connecting, with the parameter-validation error ID (<Ssl>)" -ForEach @(@{ Ssl = $true }, @{ Ssl = $false }) {
            # The empty credential is already a PSCredential, so binding it never prompts; without this check, PowerShell 7 sent unauthenticated (GetNetworkCredential returns null) and 5.1 threw a MethodInvocationException after probing the server
            $Thrown = $null
            Try { $null = Send-OZOMail @script:BaseArguments -UseSsl:$Ssl -Credential ([PSCredential]::Empty) } Catch { $Thrown = $_ }
            $Thrown | Should -Not -BeNullOrEmpty
            $Thrown.FullyQualifiedErrorId | Should -BeExactly "ParameterArgumentValidationError,Send-OZOMail"
            $Thrown.CategoryInfo.Category | Should -Be ([System.Management.Automation.ErrorCategory]::InvalidData)
            $Thrown.Exception | Should -BeOfType [System.Management.Automation.ParameterBindingException]
            $Thrown.Exception.Message | Should -Match "parameter 'Credential'\. The argument is an empty credential"
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 0 -Exactly
            $script:Clients.Count | Should -Be 0
        }
        It "declares Credential without an attribute that makes PowerShell prompt for a null value" {
            # [ValidateNotNull()], [ValidateNotNullOrEmpty()] or Mandatory make the binder run PSCredential's prompting conversion on $null
            $Parameter = (Get-Command -Name Send-OZOMail -Module OZO).Parameters["Credential"]
            $Parameter | Should -Not -BeNullOrEmpty
            $Parameter.ParameterType | Should -Be ([PSCredential])
            @($Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateNotNullAttribute] -or $_ -is [System.Management.Automation.ValidateNotNullOrEmptyAttribute] }).Count | Should -Be 0
            $Parameter.Attributes.Where({ $_ -is [System.Management.Automation.ParameterAttribute] })[0].Mandatory | Should -BeFalse
        }
        It "never prompts for a null credential, in a session whose host can't prompt (regression: 5.1 hung headless)" {
            # A runspace without a host fails any prompt at once instead of waiting, so the old declaration shows up as a
            # transformation error here instead of a hang; a timeout guards the run anyway. Nothing is mocked in that
            # runspace, but the null check comes before any connection; if a regression let the call past it, the unmocked
            # reachability probe would look up smtp.ozo-test.invalid in DNS, which fails (.invalid never resolves), so nothing is sent.
            $Shell = [PowerShell]::Create()
            Try {
                $null = $Shell.AddScript({
                        Param ($ModulePath, $Arguments)
                        Import-Module -Name $ModulePath -Force -ErrorAction Stop
                        Send-OZOMail @Arguments -UseSsl -Credential $null
                    }).AddArgument($script:OZOModulePath).AddArgument($script:BaseArguments)
                $Async = $Shell.BeginInvoke()
                $Finished = $Async.AsyncWaitHandle.WaitOne(60000)
                # Determine if the call is still waiting; stop it, so the run can't hang
                If ($Finished -eq $false) { $Shell.Stop() }
                $Finished | Should -BeTrue -Because "Send-OZOMail -Credential `$null must fail at once, not wait"
                $Output = @($Shell.EndInvoke($Async))
                $Output.Count | Should -Be 0
                $Errors = @($Shell.Streams.Error)
                $Errors.Count | Should -Be 1
                $Errors[0].FullyQualifiedErrorId | Should -BeExactly "ParameterArgumentValidationError,Send-OZOMail"
                $Errors[0].Exception.Message | Should -Not -Match "prompt|Enter your credentials|transformation"
            } Finally {
                $Shell.Dispose()
            }
        }
        It "never writes the password or user name to any stream, on success or failure (<Failure>)" -ForEach @(@{ Failure = "None" }, @{ Failure = "Smtp" }, @{ Failure = "IO" }) {
            $script:SmtpFailure = $Failure
            $Streams = @(& {
                    Try {
                        Send-OZOMail @script:BaseArguments -UseSsl -Credential $script:Credential -Verbose -ErrorAction Continue
                    } Catch {
                        $_
                    }
                } *>&1)
            $Text = ($Streams | ForEach-Object { $_ | Out-String }) -join "`n"
            $Text | Should -Not -BeNullOrEmpty
            $Text | Should -Not -Match ([Regex]::Escape($script:Secret))
            $Text | Should -Not -Match "ozo-user"
        }
        It "sends the body as HTML with -BodyAsHtml" {
            $Arguments = $script:BaseArguments.Clone()
            $Arguments.Body = "<p>Hello</p>"
            Send-OZOMail @Arguments -BodyAsHtml | Should -BeTrue
            $script:Clients[0].Sent[0].IsBodyHtml | Should -BeTrue
            $script:Clients[0].Sent[0].Body | Should -BeExactly "<p>Hello</p>"
        }
        It "shortens the SMTP timeout to 15 seconds on port 465, with or without -UseSsl" -ForEach @(@{ Ssl = $true }, @{ Ssl = $false }) {
            $null = Send-OZOMail @script:BaseArguments -Port 465 -UseSsl:$Ssl -WarningAction SilentlyContinue
            $script:Clients[0].Timeout | Should -Be 15000
        }
        It "leaves the SMTP timeout at its default on port <OtherPort>" -ForEach @(@{ OtherPort = 25 }, @{ OtherPort = 587 }) {
            $null = Send-OZOMail @script:BaseArguments -Port $OtherPort -UseSsl
            $script:Clients[0].Timeout | Should -Be 100000
        }
    }

    Context "when the session has a certificate validation callback (D4)" {
        BeforeAll {
            $SecurePassword = [System.Security.SecureString]::new()
            ForEach ($Character in "OZO-SECRET-D4".ToCharArray()) { $SecurePassword.AppendChar($Character) }
            $script:D4Credential = [PSCredential]::new("ozo-user", $SecurePassword)
        }
        BeforeEach {
            # Accept any certificate, as many admin scripts do; the outer AfterAll and this AfterEach put the session back
            $script:Callback = [System.Net.Security.RemoteCertificateValidationCallback] { $true }
            [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $script:Callback
        }
        AfterEach {
            [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $null
        }
        It "refuses -Credential with -UseSsl, before connecting, and leaves the callback in place" {
            $Thrown = $null
            Try { $null = Send-OZOMail @script:BaseArguments -Port 587 -UseSsl -Credential $script:D4Credential -WarningAction SilentlyContinue } Catch { $Thrown = $_ }
            $Thrown | Should -Not -BeNullOrEmpty
            $Thrown.Exception | Should -BeOfType [System.InvalidOperationException]
            $Thrown.Exception.Message | Should -Match "AllowCustomCertificateValidation"
            ($Thrown | Out-String) | Should -Not -Match "OZO-SECRET-D4"
            Should -Invoke -CommandName Test-OZOTcpPort -ModuleName OZO -Times 0 -Exactly
            $script:Clients.Count | Should -Be 0
            [System.Object]::ReferenceEquals([System.Net.ServicePointManager]::ServerCertificateValidationCallback, $script:Callback) | Should -BeTrue
        }
        It "sends -Credential with -UseSsl when -AllowCustomCertificateValidation is given, with a warning" {
            $Warnings = $null
            Send-OZOMail @script:BaseArguments -Port 587 -UseSsl -Credential $script:D4Credential -AllowCustomCertificateValidation -WarningVariable Warnings -WarningAction SilentlyContinue | Should -BeTrue
            @($Warnings).Count | Should -Be 1
            [String]$Warnings[0] | Should -Match "ServerCertificateValidationCallback"
            $script:Clients[0].Credentials.UserName | Should -BeExactly "ozo-user"
            [System.Object]::ReferenceEquals([System.Net.ServicePointManager]::ServerCertificateValidationCallback, $script:Callback) | Should -BeTrue
        }
        It "warns and sends with -UseSsl and no credential" {
            $Warnings = $null
            Send-OZOMail @script:BaseArguments -Port 587 -UseSsl -WarningVariable Warnings -WarningAction SilentlyContinue | Should -BeTrue
            @($Warnings).Count | Should -Be 1
            [String]$Warnings[0] | Should -Match "ServerCertificateValidationCallback"
            $script:Clients[0].Sent.Count | Should -Be 1
            [System.Object]::ReferenceEquals([System.Net.ServicePointManager]::ServerCertificateValidationCallback, $script:Callback) | Should -BeTrue
        }
        It "neither warns nor refuses without -UseSsl, because no certificate is checked" {
            $Warnings = $null
            Send-OZOMail @script:BaseArguments -WarningVariable Warnings -WarningAction SilentlyContinue | Should -BeTrue
            @($Warnings).Count | Should -Be 0
        }
        It "still refuses -Credential without -UseSsl, even with -AllowCustomCertificateValidation" {
            { Send-OZOMail @script:BaseArguments -Credential $script:D4Credential -AllowCustomCertificateValidation } | Should -Throw -ExceptionType ([System.ArgumentException])
        }
    }

    Context "when the session has no certificate validation callback" {
        It "neither warns nor needs -AllowCustomCertificateValidation for -Credential with -UseSsl" {
            $SecurePassword = [System.Security.SecureString]::new()
            ForEach ($Character in "x".ToCharArray()) { $SecurePassword.AppendChar($Character) }
            $Warnings = $null
            Send-OZOMail @script:BaseArguments -Port 587 -UseSsl -Credential ([PSCredential]::new("ozo-user", $SecurePassword)) -WarningVariable Warnings -WarningAction SilentlyContinue | Should -BeTrue
            @($Warnings).Count | Should -Be 0
        }
    }
}

Describe "Test-OZOTcpPort (private)" {
    BeforeAll {
        # Listen on a free loopback port; nothing leaves the computer
        $script:Listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
        $script:Listener.Start()
        $script:OpenPort = ([System.Net.IPEndPoint]$script:Listener.LocalEndpoint).Port
        # Find a loopback port with nothing listening: take a free one and release it at once
        $Probe = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
        $Probe.Start()
        $script:ClosedPort = ([System.Net.IPEndPoint]$Probe.LocalEndpoint).Port
        $Probe.Stop()
    }
    AfterAll {
        $script:Listener.Stop()
    }
    It "is not exported" {
        Get-Command -Name Test-OZOTcpPort -Module OZO -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
    It "returns True for a port that accepts connections" {
        & $script:OZOModule { param($Port) Test-OZOTcpPort -ComputerName "127.0.0.1" -Port $Port } $script:OpenPort | Should -BeTrue
    }
    It "returns False, without an error, for a port that refuses connections" {
        $Result = @(& $script:OZOModule { param($Port) Test-OZOTcpPort -ComputerName "127.0.0.1" -Port $Port -ErrorAction Stop } $script:ClosedPort)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [Boolean]
        $Result[0] | Should -BeFalse
    }
}
