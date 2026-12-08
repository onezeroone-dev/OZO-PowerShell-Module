<#
    .SYNOPSIS
    Test doubles for the OZO module's unit tests.
    .DESCRIPTION
    Dot-source this file in a BeforeAll block. It defines:

    - OZOFakeRandomNumberGenerator, a RandomNumberGenerator that returns queued byte values, so Get-OZOSecureRandomIndex can be tested deterministically, including its rejection of biased values.
    - OZOFakeSmtpClient, a stand-in for System.Net.Mail.SmtpClient. Its Send method records a snapshot of the message and never opens a network connection. It can throw an SmtpException, an InvalidOperationException or an IOException on request. Because it is a PowerShell class, its exceptions reach the caller's Catch blocks with their own types, as a real .NET method's do (a ScriptMethod's exceptions arrive wrapped in a MethodInvocationException instead).
    - New-OZOFakeRandomNumberGenerator and New-OZOFakeSmtpClient, which create them; class types defined in a dot-sourced file are not always resolvable by name from a test's script blocks, so tests use these functions.
    - Invoke-OZOChildSession, which runs a command in a child session of the same PowerShell edition as the test run.
#>

# A random-number generator that returns queued values in order
class OZOFakeRandomNumberGenerator : System.Security.Cryptography.RandomNumberGenerator {
    # The values to return, each as a 32-bit unsigned integer
    [System.Collections.Generic.Queue[UInt32]]$Values = [System.Collections.Generic.Queue[UInt32]]::new()
    # The number of times GetBytes was called
    [Int32]$Calls = 0
    # Fill the buffer with the next queued value, in little-endian byte order as BitConverter reads it
    [void] GetBytes([Byte[]]$Data) {
        $this.Calls++
        # Determine if the queue is empty
        If ($this.Values.Count -eq 0) {
            # Queue is empty; fail loudly rather than loop forever
            throw "OZOFakeRandomNumberGenerator ran out of queued values after $($this.Calls - 1) calls."
        }
        [Byte[]]$Bytes = [BitConverter]::GetBytes([UInt32]$this.Values.Dequeue())
        # Determine if the machine is big-endian
        If ([BitConverter]::IsLittleEndian -eq $false) {
            # Machine is big-endian; reverse so BitConverter.ToUInt32 reads the same value back
            [Array]::Reverse($Bytes)
        }
        [Array]::Copy($Bytes, $Data, [Math]::Min($Bytes.Length, $Data.Length))
    }
    # Satisfy the base class on .NET Framework, where this member may be abstract
    [void] GetNonZeroBytes([Byte[]]$Data) {
        throw "GetNonZeroBytes is not used by the OZO module."
    }
}

# A stand-in for System.Net.Mail.SmtpClient that never sends anything
class OZOFakeSmtpClient {
    [String]$HostName
    [Int32]$Port
    # None, Smtp, InvalidOperation, Authentication or IO: the exception Send throws, if any
    [String]$Failure = "None"
    [Boolean]$Disposed = $false
    # Set by the module, as on a real SmtpClient
    [Boolean]$EnableSsl = $false
    [System.Net.ICredentialsByHost]$Credentials = $null
    [Int32]$Timeout = 100000
    [System.Collections.Generic.List[Hashtable]]$Sent = [System.Collections.Generic.List[Hashtable]]::new()
    OZOFakeSmtpClient([String]$HostName, [Int32]$Port, [String]$Failure) {
        $this.HostName = $HostName
        $this.Port = $Port
        $this.Failure = $Failure
    }
    # Record a snapshot of the message, which the module disposes after sending
    [void] Send([System.Net.Mail.MailMessage]$Message) {
        $this.Sent.Add(@{
            To          = @($Message.To | ForEach-Object { $_.Address })
            ToDisplay   = @($Message.To | ForEach-Object { $_.DisplayName })
            Cc          = @($Message.CC | ForEach-Object { $_.Address })
            Bcc         = @($Message.Bcc | ForEach-Object { $_.Address })
            From        = $Message.From.Address
            FromDisplay = $Message.From.DisplayName
            Subject     = $Message.Subject
            Body        = $Message.Body
            Attachments = @($Message.Attachments | ForEach-Object { $_.Name })
            IsBodyHtml  = $Message.IsBodyHtml
            EnableSsl   = $this.EnableSsl
        })
        # Determine which failure, if any, to simulate
        Switch ($this.Failure) {
            "Smtp" { throw [System.Net.Mail.SmtpException]::new("Simulated SMTP failure.") }
            "InvalidOperation" { throw [System.InvalidOperationException]::new("Simulated invalid operation.") }
            "Authentication" { throw [System.Security.Authentication.AuthenticationException]::new("Simulated untrusted certificate.") }
            "IO" { throw [System.IO.IOException]::new("Simulated I/O failure.") }
        }
    }
    [void] Dispose() {
        $this.Disposed = $true
    }
}

Function New-OZOFakeRandomNumberGenerator {
    # Return a fake generator that yields the given values in order
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Creates an object in memory; changes no system state.")]
    Param ([Parameter(Mandatory = $true)][UInt32[]]$Values)
    $Generator = [OZOFakeRandomNumberGenerator]::new()
    ForEach ($Value in $Values) { $Generator.Values.Enqueue($Value) }
    return $Generator
}

Function New-OZOFakeSmtpClient {
    # Return a fake SMTP client
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Creates an object in memory; changes no system state.")]
    Param (
        [Parameter(Mandatory = $true)][String]$HostName,
        [Parameter(Mandatory = $true)][Int32]$Port,
        [Parameter(Mandatory = $false)][ValidateSet("None", "Smtp", "InvalidOperation", "Authentication", "IO")][String]$Failure = "None"
    )
    return [OZOFakeSmtpClient]::new($HostName, $Port, $Failure)
}

Function Invoke-OZOChildSession {
    <#
        .SYNOPSIS
        Runs PowerShell with the given arguments in a child process of the same edition and returns its trimmed output as one string.
    #>
    Param ([Parameter(Mandatory = $true)][String[]]$ArgumentList)
    # Get the path of the running PowerShell executable (pwsh.exe or powershell.exe)
    $Executable = (Get-Process -Id $PID).Path
    return ([String](& $Executable @ArgumentList 2>&1)).Trim()
}
