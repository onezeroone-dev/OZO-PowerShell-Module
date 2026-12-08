<#
    .SYNOPSIS
    Runs the OZO module's opt-in live tests against a real Postfix relay.
    .DESCRIPTION
    Runs Tests\Integration\Send-OZOMail.Live.Tests.ps1, which sends real messages to a test Postfix relay in the OZO Linux Lab to prove that Send-OZOMail fails closed over STARTTLS: it returns False and sends no credential when the server offers no STARTTLS or presents an untrusted certificate, and delivers over a trusted certificate. Invoke-UnitTests.ps1 never runs these tests. The relay's setup is described in agents-documentation/KNOWLEDGE.md ("Live TLS test relay").

    Nothing secret is stored in the repository: the credential is asked for, or passed in, at run time. The tests send mail only to the relay's own test domain; the relay must not deliver anywhere else.

    Run it in both PowerShell 7 and Windows PowerShell 5.1. It exits with 0 only when the whole run passed; otherwise with the number of failed tests, containers and blocks (at least 1).
    .PARAMETER MailServer
    The relay's host name or IP address, as named in its trusted certificate.
    .PARAMETER PlainPort
    The port where the relay offers no STARTTLS but does offer AUTH in clear text (a bait). The default is 2525.
    .PARAMETER UntrustedPort
    The port where the relay offers STARTTLS with a self-signed certificate that this computer doesn't trust. The default is 2526.
    .PARAMETER TrustedPort
    The port where the relay requires STARTTLS with a certificate this computer trusts. The default is 587.
    .PARAMETER From
    The sender address for the test messages.
    .PARAMETER To
    A recipient in the relay's local test domain, whose mailbox MailboxPath names.
    .PARAMETER Credential
    The relay's SMTP AUTH test account. Prompted for if not given.
    .PARAMETER SshTarget
    Optional. An SSH config alias for the relay's restricted tester key (for example ozo-relay), used to read the relay's clock, its filtered smtpd log and the test mailbox. The key's forced command accepts only "time", "log <epoch>" and "count <token>". Without it, the log and mailbox checks are skipped with a reason; the release gate needs them.
    .PARAMETER MailboxPath
    Optional, kept for compatibility. The recipient's mailbox on the relay, /var/mail/ozotest; the relay's "count" verb reads that fixed mailbox, so the value isn't sent.
    .PARAMETER Output
    Specifies the Pester output verbosity: None, Normal, Detailed or Diagnostic. The default is Detailed.
    .EXAMPLE
    pwsh -NoProfile -File .\Tests\Invoke-LiveTests.ps1 -MailServer 172.16.1.4 -From ozo@ozo-test.lab -To ozotest@ozo-test.lab -SshTarget ozo-relay -MailboxPath /var/mail/ozotest
    Prompts for the relay's test credential, then runs the live tests in PowerShell 7.
    .EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-LiveTests.ps1 -MailServer 172.16.1.4 -From ozo@ozo-test.lab -To ozotest@ozo-test.lab -SshTarget ozo-relay -MailboxPath /var/mail/ozotest
    Prompts for the relay's test credential, then runs the live tests in Windows PowerShell 5.1.
#>

# Parameters
[CmdletBinding()]
Param (
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][String]$MailServer,
    [Parameter(Mandatory = $false)][ValidateRange(1, 65535)][Int32]$PlainPort = 2525,
    [Parameter(Mandatory = $false)][ValidateRange(1, 65535)][Int32]$UntrustedPort = 2526,
    [Parameter(Mandatory = $false)][ValidateRange(1, 65535)][Int32]$TrustedPort = 587,
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][String]$From,
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][String]$To,
    [Parameter(Mandatory = $false)][PSCredential]$Credential,
    [Parameter(Mandatory = $false)][String]$SshTarget = "",
    [Parameter(Mandatory = $false)][String]$MailboxPath = "",
    [Parameter(Mandatory = $false)][ValidateSet("None", "Normal", "Detailed", "Diagnostic")][String]$Output = "Detailed"
)
# Determine if no credential was given
If ($null -eq $Credential) {
    # No credential; ask for the relay's test account
    $Credential = Get-Credential -Message "SMTP AUTH test account on $MailServer"
}
# Import Pester 5.5 or later; Windows PowerShell 5.1 ships with Pester 3.4
Import-Module -Name Pester -MinimumVersion 5.5.0 -ErrorAction Stop
# Pass the settings to the test file as container data
$Container = New-PesterContainer -Path (Join-Path -Path $PSScriptRoot -ChildPath "Integration\Send-OZOMail.Live.Tests.ps1") -Data @{
    MailServer    = $MailServer
    PlainPort     = $PlainPort
    UntrustedPort = $UntrustedPort
    TrustedPort   = $TrustedPort
    From          = $From
    To            = $To
    Credential    = $Credential
    SshTarget     = $SshTarget
    MailboxPath   = $MailboxPath
}
$Configuration = New-PesterConfiguration
$Configuration.Run.Container = $Container
$Configuration.Run.PassThru = $true
$Configuration.Output.Verbosity = $Output
# Run the tests
$Result = Invoke-Pester -Configuration $Configuration
# Iterate over the skipped tests; warn about each one, so a skip is never silent
ForEach ($Test in @($Result.Skipped | Where-Object { $null -ne $_ })) {
    Write-Warning -Message ("Skipped: " + $Test.ExpandedPath)
}
# Determine if the run did not pass
If ($Result.Result -ne "Passed") {
    # Run did not pass; exit with the number of failed tests, containers and blocks, and at least 1
    exit ([Math]::Max(1, ($Result.FailedCount + $Result.FailedContainersCount + $Result.FailedBlocksCount)))
}
# Run passed; exit with 0
exit 0
