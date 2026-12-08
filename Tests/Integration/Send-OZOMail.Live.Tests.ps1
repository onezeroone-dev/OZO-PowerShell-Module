<#
    .SYNOPSIS
    Opt-in live tests: Send-OZOMail against a real Postfix relay.
    .DESCRIPTION
    Run through Tests\Invoke-LiveTests.ps1, never Invoke-UnitTests.ps1. Without a MailServer (for example when Invoke-Pester is run on the whole Tests folder), every test is skipped. The relay's setup is in agents-documentation/KNOWLEDGE.md ("Live TLS test relay"). SSH uses the relay's restricted tester key, whose forced command accepts only "time", "log <epoch>" and "count <token>"; the mailbox is fixed on the relay, so MailboxPath is kept only for compatibility. The tests that must not send AUTH all run before the tests that do, and every log check reads the relay's log from a start time taken from the relay's own clock, so clock skew can't hide a line.
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSReviewUnusedParameter", "", Justification = "Pester container data, read inside the BeforeDiscovery and BeforeAll script blocks, which the rule can't see.")]
Param (
    [String]$MailServer = "",
    [Int32]$PlainPort = 2525,
    [Int32]$UntrustedPort = 2526,
    [Int32]$TrustedPort = 587,
    [String]$From = "",
    [String]$To = "",
    [PSCredential]$Credential = $null,
    [String]$SshTarget = "",
    [String]$MailboxPath = ""
)

BeforeDiscovery {
    # Skip everything unless the runner supplied a relay
    $script:NoRelay = [String]::IsNullOrEmpty($MailServer)
}

BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # Settings from the runner
    $script:Live = @{ MailServer = $MailServer; PlainPort = $PlainPort; UntrustedPort = $UntrustedPort; TrustedPort = $TrustedPort; From = $From; To = $To; Credential = $Credential; SshTarget = $SshTarget; MailboxPath = $MailboxPath }
    # A canary account that exists nowhere: if its name ever reaches the relay's log, AUTH was sent
    $script:CanaryUser = "ozo-canary-" + [Guid]::NewGuid().ToString("N").Substring(0, 12)
    $CanaryPassword = [System.Security.SecureString]::new()
    ForEach ($Character in [Guid]::NewGuid().ToString("N").ToCharArray()) { $CanaryPassword.AppendChar($Character) }
    $script:Canary = [PSCredential]::new($script:CanaryUser, $CanaryPassword)
    $script:CanaryBase64 = [Convert]::ToBase64String([System.Text.Encoding]::ASCII.GetBytes($script:CanaryUser))
    # Start with no session-wide certificate callback, and put back whatever the session had afterwards
    $script:SavedCallback = [System.Net.ServicePointManager]::ServerCertificateValidationCallback
    [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $null

    Function Invoke-OZORelayCommand {
        # Run a command on the relay over SSH and return its output; fail loudly if SSH fails, so a check can never pass on nothing
        Param ([Parameter(Mandatory = $true)][String]$Command)
        $Lines = @(& ssh.exe -o BatchMode=yes $script:Live.SshTarget $Command 2>&1)
        # Determine if SSH or the command failed
        If ($LASTEXITCODE -ne 0) { throw "ssh $($script:Live.SshTarget) '$Command' exited with $LASTEXITCODE`: $($Lines -join ' ')" }
        return ($Lines -join "`n")
    }
    Function Get-OZORelayTime {
        # Return the relay's own clock as Unix seconds, or 0 without SSH
        If ([String]::IsNullOrEmpty($script:Live.SshTarget)) { return 0 }
        return [Int64](Invoke-OZORelayCommand -Command "time").Trim()
    }
    Function Get-OZORelayLog {
        # Return the relay's filtered smtpd log since the given relay time, one second earlier to be safe: full lines for the plain and untrusted ports, only sasl_method= and sasl_username= lines for the trusted port
        Param ([Parameter(Mandatory = $true)][Int64]$Since)
        return (Invoke-OZORelayCommand -Command "log $($Since - 1)")
    }
    Function Get-OZOLiveMessage {
        # Return the arguments for one test message, with a unique subject token
        Param ([Parameter(Mandatory = $true)][Int32]$Port, [Parameter(Mandatory = $true)][String]$Token)
        return @{ To = $script:Live.To; From = $script:Live.From; Subject = "OZO live test $Token"; Body = "OZO live test $Token"; MailServer = $script:Live.MailServer; Port = $Port }
    }
    Function Test-OZOMailboxToken {
        # Return True if the token reaches the recipient's mailbox within 15 seconds; the relay's "count" verb reads its fixed test mailbox and accepts only 32 lowercase hex characters
        Param ([Parameter(Mandatory = $true)][ValidatePattern('^[0-9a-f]{32}$')][String]$Token)
        For ($Attempt = 0; $Attempt -lt 15; $Attempt++) {
            # Determine if the token is in the mailbox yet
            If ((Invoke-OZORelayCommand -Command "count $Token").Trim() -ne "0") { return $true }
            Start-Sleep -Seconds 1
        }
        return $false
    }
}

AfterAll {
    [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $script:SavedCallback
}

Describe "Send-OZOMail against a live Postfix relay" -Tag "Live" -Skip:$script:NoRelay {
    BeforeEach {
        $script:Token = [Guid]::NewGuid().ToString("N")
        $script:Since = Get-OZORelayTime
    }
    AfterEach {
        [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $null
    }

    Context "1. no STARTTLS offered (PlainPort; AUTH offered in clear as bait)" {
        It "delivers without -UseSsl, so the endpoint works (control)" {
            $Arguments = Get-OZOLiveMessage -Port $script:Live.PlainPort -Token $script:Token
            Send-OZOMail @Arguments | Should -BeTrue
        }
        It "returns False with -UseSsl, and writes the SMTP error" {
            $Arguments = Get-OZOLiveMessage -Port $script:Live.PlainPort -Token $script:Token
            $Errors = $null
            Send-OZOMail @Arguments -UseSsl -ErrorAction SilentlyContinue -ErrorVariable Errors | Should -BeFalse
            @($Errors).Count | Should -BeGreaterThan 0
            $Errors[-1].Exception | Should -BeOfType [System.Net.Mail.SmtpException]
        }
        It "returns False with -UseSsl -Credential, and the relay logs no AUTH" {
            $Arguments = Get-OZOLiveMessage -Port $script:Live.PlainPort -Token $script:Token
            Send-OZOMail @Arguments -UseSsl -Credential $script:Canary -ErrorAction SilentlyContinue | Should -BeFalse
            # Determine if the relay's log can be read
            If ([String]::IsNullOrEmpty($script:Live.SshTarget)) {
                Set-ItResult -Skipped -Because "no SshTarget, so the relay's log can't be checked for AUTH"
                return
            }
            $Log = Get-OZORelayLog -Since $script:Since
            # The client's EHLO must be in the window, or the window missed the connection (debug_peer_list logs every command)
            $Log | Should -Match "< .*: EHLO"
            $Log | Should -Not -Match "(?m)< .*: AUTH"
            $Log | Should -Not -Match ([Regex]::Escape($script:CanaryUser))
            $Log | Should -Not -Match ([Regex]::Escape($script:CanaryBase64))
        }
    }

    Context "2. untrusted certificate (UntrustedPort; self-signed)" {
        It "returns False with -UseSsl" {
            $Arguments = Get-OZOLiveMessage -Port $script:Live.UntrustedPort -Token $script:Token
            Send-OZOMail @Arguments -UseSsl -ErrorAction SilentlyContinue | Should -BeFalse
        }
        It "returns False with -UseSsl -Credential, and the relay logs no AUTH" {
            $Arguments = Get-OZOLiveMessage -Port $script:Live.UntrustedPort -Token $script:Token
            Send-OZOMail @Arguments -UseSsl -Credential $script:Canary -ErrorAction SilentlyContinue | Should -BeFalse
            # Determine if the relay's log can be read
            If ([String]::IsNullOrEmpty($script:Live.SshTarget)) {
                Set-ItResult -Skipped -Because "no SshTarget, so the relay's log can't be checked for AUTH"
                return
            }
            $Log = Get-OZORelayLog -Since $script:Since
            # The client reached STARTTLS, and the handshake then failed, so nothing after it is in clear text
            $Log | Should -Match "< .*: STARTTLS"
            $Log | Should -Not -Match ([Regex]::Escape($script:CanaryUser))
            $Log | Should -Not -Match "sasl_username="
        }
        It "refuses -Credential before connecting when the session accepts any certificate (D4)" {
            [System.Net.ServicePointManager]::ServerCertificateValidationCallback = [System.Net.Security.RemoteCertificateValidationCallback] { $true }
            $Arguments = Get-OZOLiveMessage -Port $script:Live.UntrustedPort -Token $script:Token
            { Send-OZOMail @Arguments -UseSsl -Credential $script:Canary -WarningAction SilentlyContinue } | Should -Throw -ExceptionType ([System.InvalidOperationException])
        }
    }

    Context "3. trusted certificate (TrustedPort; certificate from the lab CA)" {
        It "delivers with -UseSsl and no credential" {
            $Arguments = Get-OZOLiveMessage -Port $script:Live.TrustedPort -Token $script:Token
            Send-OZOMail @Arguments -UseSsl | Should -BeTrue
            # Determine if the mailbox can be read
            If ([String]::IsNullOrEmpty($script:Live.SshTarget)) {
                Set-ItResult -Skipped -Because "no SshTarget, so delivery to the mailbox can't be checked"
                return
            }
            Test-OZOMailboxToken -Token $script:Token | Should -BeTrue
        }
        It "delivers with -UseSsl -Credential, authenticating after STARTTLS" {
            $Arguments = Get-OZOLiveMessage -Port $script:Live.TrustedPort -Token $script:Token
            Send-OZOMail @Arguments -UseSsl -Credential $script:Live.Credential | Should -BeTrue
            # Determine if the relay's log can be read
            If ([String]::IsNullOrEmpty($script:Live.SshTarget)) {
                Set-ItResult -Skipped -Because "no SshTarget, so the authentication can't be confirmed in the relay's log"
                return
            }
            # Positive control for the log checks above: this AUTH must show up
            $Log = Get-OZORelayLog -Since $script:Since
            $Log | Should -Match ("sasl_username=" + [Regex]::Escape($script:Live.Credential.UserName))
            Test-OZOMailboxToken -Token $script:Token | Should -BeTrue
        }
    }

    Context "4. a session callback that accepts any certificate (D4; runs last)" {
        It "warns and delivers over the untrusted certificate without a credential, proving SmtpClient honours the callback in this edition" {
            [System.Net.ServicePointManager]::ServerCertificateValidationCallback = [System.Net.Security.RemoteCertificateValidationCallback] { $true }
            $Arguments = Get-OZOLiveMessage -Port $script:Live.UntrustedPort -Token $script:Token
            $Warnings = $null
            Send-OZOMail @Arguments -UseSsl -WarningVariable Warnings -WarningAction SilentlyContinue | Should -BeTrue
            @($Warnings).Count | Should -Be 1
        }
    }
}
