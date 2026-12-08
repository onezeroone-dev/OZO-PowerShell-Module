# Copyright (C) 2024-2026 Andy Lievertz
# This module is free software, released under the GNU General Public License,
# version 2 only (GPL-2.0-only). It comes with no warranty, to the extent permitted
# by law; see sections 11 and 12 of the licence:
# https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
# SPDX-License-Identifier: GPL-2.0-only

# Report uninitialised variables, missing properties and other mistakes in this module's own code
Set-StrictMode -Version Latest

Function Get-OZO64BitPowerShell {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Returns True if the PowerShell environment is 64-bit and otherwise False.
        .EXAMPLE
        Get-OZO64BitPowerShell
        True
        .OUTPUTS
        System.Boolean
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZO64BitPowerShell.md
    #>
    # Parameters; none, and no CmdletBinding, so stray arguments are ignored as they always have been
    [OutputType([Boolean])] Param()
    # Return
    return [System.Environment]::Is64BitProcess
}

Function Get-OZO8601Date {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Returns the current local date, optionally including local time. Time values do not include a time-zone offset. The result uses the Gregorian calendar and these exact separators whatever the current culture.
        .PARAMETER Pretty
        Include punctuation and spacing for a more human-readable date string.
        .PARAMETER Time
        Include the time.
        .EXAMPLE
        Get-OZO8601Date
        20250215
        .EXAMPLE
        Get-OZO8601Date -Pretty
        2025-02-15
        .EXAMPLE
        Get-OZO8601Date -Time
        20250215171532
        .EXAMPLE
        Get-OZO8601Date -Pretty -Time
        2025-02-15 17:15:32
        .OUTPUTS
        System.String
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZO8601Date.md
    #>
    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param(
        [Parameter(Mandatory=$false,HelpMessage="Include punctuation and spacing")][Switch]$Pretty,
        [Parameter(Mandatory=$false,HelpMessage="Include the time")][Switch]$Time
    )
    # Get the datetime object for the current date and time
    [DateTime]$dateTime = (Get-Date)
    # Format with the invariant culture, so the calendar and the time separator never follow the current culture
    [System.Globalization.CultureInfo]$Invariant = [System.Globalization.CultureInfo]::InvariantCulture
    # Determine if Pretty and Time were specified
    If ($Pretty -eq $true -And $Time -eq $true) {
        # Pretty and Time were specified
        return $dateTime.ToString("yyyy-MM-dd HH:mm:ss",$Invariant)
    # Determine if only Pretty was specified
    } ElseIf ($Pretty -eq $true -And $Time -eq $false) {
        # Only Pretty was specified
        return $dateTime.ToString("yyyy-MM-dd",$Invariant)
    # Determine if only Time was specified
    } ElseIf ($Pretty -eq $false -And $Time -eq $true) {
        # Only Time was specified
        return $dateTime.ToString("yyyyMMddHHmmss",$Invariant)
    # Determine if neither Pretty nor Time were specified
    } Else {
        # Neither Pretty or Time were specified
        return $dateTime.ToString("yyyyMMdd",$Invariant)
    }
}

Function Get-OZOHostname {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Returns the hostname for a given fully qualified domain name ("FQDN"). If executed without parameters, it returns the hostname of the running system.
        .PARAMETER FQDN
        The fully qualified domain name.
        .EXAMPLE
        Get-OZOHostname -FQDN "example.contoso.com"
        example
        .EXAMPLE
        Get-OZOHostname
        DESKTOP-OZO80202
        .OUTPUTS
        System.String
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOHostname.md
    #>
    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param (
        [Parameter(Mandatory=$false,HelpMessage="The fully qualified domain name",ValueFromPipeline=$true)][String]$FQDN
    )
    # Process each FQDN supplied through the pipeline
    Process {
        # Determine if FQDN is null or empty
        If ([String]::IsNullOrEmpty($FQDN)) {
            # FQDN is null or empty; return the local hostname
            $Env:COMPUTERNAME
        } Else {
            # FQDN is not null or empty; parse and return the hostname
            ($FQDN -Split "\.",2)[0]
        }
    }
}

Function Get-OZONumberIsOdd {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Returns True if the number is odd and otherwise False.
        .PARAMETER Number
        The number to evaluate. Accepts pipeline input.
        .EXAMPLE
        Get-OZONumberIsOdd -Number 5
        True
        .EXAMPLE
        Get-OZONumberIsOdd -Number 4
        False
        .OUTPUTS
        System.Boolean
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZONumberIsOdd.md
    #>
    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true,HelpMessage="The number to evaluate",ValueFromPipeline=$true)][Int32]$Number
    )
    # Return whether each pipeline number is odd
    Process {
        [Boolean]($Number%2)
    }
}

# Private helper (not exported): returns True if the host's own command-line arguments include -NonInteractive
Function Test-OZOHostNonInteractive {
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true)][AllowEmptyCollection()][AllowEmptyString()][String[]]$ArgumentList
    )
    # Host parameters, from "pwsh -?" (about_Pwsh) and "powershell.exe -?" (about_PowerShell_exe): each name maps to its shortest accepted abbreviation, because both hosts accept any prefix of a name that is at least that long; the alias lists hold the short names that are not prefixes
    # Parameters that start a script or command; everything after them belongs to the script or command
    [Hashtable]$StopParameters = @{ "file" = "f"; "command" = "c"; "encodedcommand" = "e"; "commandwithargs" = "commandwithargs" }
    [String[]]$StopAliases = @("ec","cwa")
    # Parameters that take a value in the next argument, which must not be mistaken for a script path; -Version takes a value in Windows PowerShell and is a switch that exits at once in PowerShell 7
    [Hashtable]$ValueParameters = @{ "configurationfile" = "configurationfile"; "configurationname" = "config"; "custompipename" = "custompipename"; "encodedarguments" = "encodeda"; "executionpolicy" = "ex"; "inputformat" = "inp"; "outputformat" = "o"; "psconsolefile" = "psconsolefile"; "settingsfile" = "settings"; "version" = "v"; "windowstyle" = "w"; "workingdirectory" = "wo" }
    [String[]]$ValueAliases = @("ea","ep","if","of","wd")
    # Iterate through the arguments
    For ([Int32]$Index = 0; $Index -lt $ArgumentList.Count; $Index++) {
        [String]$Argument = $ArgumentList[$Index]
        # Determine if the argument is not a host parameter (a script path passed without -File); everything after it belongs to the script
        If ($Argument -notmatch '^(-|/)') {
            # Argument is a script path; stop looking
            break
        }
        # Determine if a value is attached with a colon (-ep:Bypass); neither host accepts that form (verified on 5.1 and 7): Windows PowerShell treats the argument as the start of the command text, and PowerShell 7 refuses to start
        If ($Argument.Contains(":")) {
            # Argument starts the command text; stop looking
            break
        }
        # Get the parameter name without its leading dashes or slash, in lower case
        [String]$Name = $Argument.TrimStart('-','/').ToLowerInvariant()
        # Determine if the name is empty (a bare "-" or "--"); nothing to match
        If ($Name.Length -eq 0) {
            # Name is empty; go on to the next argument
            continue
        }
        # Determine if the parameter is -NonInteractive or an abbreviation of it (at least "-noni", the shortest that both hosts accept)
        If ($Name.Length -ge 4 -And "noninteractive".StartsWith($Name)) {
            # PowerShell was started with -NonInteractive; return
            return $true
        }
        # Determine if the parameter takes a value
        If ($ValueAliases -contains $Name -Or @($ValueParameters.Keys | Where-Object { $_.StartsWith($Name) -And $Name.Length -ge $ValueParameters[$_].Length }).Count -gt 0) {
            # Parameter takes a value; skip the value
            $Index++
            continue
        }
        # Determine if the parameter starts a script or command
        If ($StopAliases -contains $Name -Or @($StopParameters.Keys | Where-Object { $_.StartsWith($Name) -And $Name.Length -ge $StopParameters[$_].Length }).Count -gt 0) {
            # Parameter starts a script or command; stop looking
            break
        }
    }
    # Return
    return $false
}

Function Get-OZOUserInteractive {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Returns True if the PowerShell session is user-interactive and otherwise False. A session is not user-interactive when the process is not interactive, or when PowerShell was started with -NonInteractive (in which case prompts such as Read-Host fail). Only the host's own parameters count: -NonInteractive after -File or -Command belongs to the script or command and is ignored.
        .EXAMPLE
        Get-OZOUserInteractive
        True
        .OUTPUTS
        System.Boolean
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOUserInteractive.md
    #>
    # Parameters; none, and no CmdletBinding, so stray arguments are ignored as they always have been
    [OutputType([Boolean])] Param()
    # Determine if the process is not user-interactive (e.g., a service or a task that runs whether or not a user is logged on)
    If ([System.Environment]::UserInteractive -eq $false) {
        # Process is not user-interactive; return
        return $false
    }
    # Determine if the host was started with -NonInteractive, reading its arguments after the executable path
    If ((Test-OZOHostNonInteractive -ArgumentList @([System.Environment]::GetCommandLineArgs() | Select-Object -Skip 1)) -eq $true) {
        # Host was started with -NonInteractive; return
        return $false
    }
    # Return
    return $true
}

Function Get-OZOYesNo {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Prompts the user for a Yes or No response, ignores empty input, and returns the lowercase first letter. Throws a terminating error when there is no more input (standard input is redirected and has ended) and when the session cannot prompt (PowerShell was started with -NonInteractive).
        .EXAMPLE
        Get-OZOYesNo
        (Y/N): y
        y
        .OUTPUTS
        System.String
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOYesNo.md
    #>
    # Parameters; none, and no CmdletBinding, so stray arguments are ignored as they always have been
    [OutputType([String])] Param()
    # Variables
    [String] $Response = $null
    # Loop until a valid response is received
    Do {
        $InputResponse = Read-Host "(Y/N)"
        # Determine if there is no more input; Read-Host returns null at the end of redirected input, and an empty string for an empty line
        If ($null -eq $InputResponse) {
            # No more input; stop rather than ask forever
            throw [System.IO.EndOfStreamException]::new("Get-OZOYesNo received no answer: standard input has ended.")
        }
        # Determine if the response is empty or whitespace-only
        If ([String]::IsNullOrWhiteSpace($InputResponse)) {
            # Response is empty; ignore it
            $Response = ""
        } Else {
            # Normalize the first non-whitespace character
            $Response = $InputResponse.Trim().Substring(0,1).ToLowerInvariant()
        }
    } Until ($Response -eq "y" -Or $Response -eq "n")
    # Return the validated response
    return $Response
}

Function Get-OZOSecureRandomIndex {
    <#
        .SYNOPSIS
        Returns a cryptographically secure random integer from zero up to, but not including, an upper bound.
        .DESCRIPTION
        Returns an unbiased, cryptographically secure random integer from zero up to, but not including, the specified upper bound. It reads 32-bit values from the supplied generator and rejects any value at or above the largest multiple of the upper bound, so every result is equally likely (no modulo bias). New-OZOSecurePassword uses it.
        .PARAMETER UpperBound
        The exclusive upper bound for the returned index. Must be between 1 and 32767.
        .PARAMETER Generator
        A System.Security.Cryptography.RandomNumberGenerator instance used to obtain random bytes. The caller is responsible for disposing of it.
        .EXAMPLE
        $Generator = [System.Security.Cryptography.RandomNumberGenerator]::Create(); Get-OZOSecureRandomIndex -UpperBound 10 -Generator $Generator; $Generator.Dispose()
        4
        .OUTPUTS
        System.Int32
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOSecureRandomIndex.md
    #>
    [CmdLetBinding()] [OutputType([Int32])] Param(
        [Parameter(Mandatory=$true)][ValidateRange(1,32767)][Int32]$UpperBound,
        [Parameter(Mandatory=$true)][System.Security.Cryptography.RandomNumberGenerator]$Generator
    )
    # Allocate bytes for an unsigned 32-bit random value
    [Byte[]]$Bytes = New-Object Byte[] 4
    # Find the largest divisible range to avoid modulo bias
    [UInt64]$Range = 4294967296
    [UInt64]$Bound = $UpperBound
    [UInt64]$Limit = $Range - ($Range % $Bound)
    # Reject values outside the divisible range
    Do {
        $Generator.GetBytes($Bytes)
        [UInt64]$Value = [BitConverter]::ToUInt32($Bytes,0)
    } While ($Value -ge $Limit)
    # Return an index within the requested upper bound
    return [Int32]($Value % $Bound)
}

Function New-OZOSecurePassword {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Returns a randomly generated password, as a plain-text string by default or as a read-only SecureString with -AsSecureString. Characters are drawn with a cryptographically secure random-number generator.
        .PARAMETER CharacterCount
        The total number of characters in the string. Defaults to 16. Must be between 2 and 32767.
        .PARAMETER SpecialsCount
        The number of special characters. Defaults to 2 and must be between 0 and CharacterCount.
        .PARAMETER RequireEachClass
        Guarantees at least one uppercase letter, one lowercase letter and one digit, which with any special characters meets the Active Directory complexity rule. Passwords that lack a class are discarded and generated again, so every acceptable password stays equally likely. Requires at least three non-special characters (CharacterCount minus SpecialsCount).
        .PARAMETER AsSecureString
        Returns the password as a read-only System.Security.SecureString instead of a plain-text string.
        .EXAMPLE
        (New-OZOSecurePassword).Length
        16
        .EXAMPLE
        (New-OZOSecurePassword -CharacterCount 64 -SpecialsCount 16).Length
        64
        .EXAMPLE
        New-OZOSecurePassword -CharacterCount 20 -RequireEachClass -AsSecureString
        System.Security.SecureString
        .OUTPUTS
        System.String, or System.Security.SecureString with -AsSecureString.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/New-OZOSecurePassword.md
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Returns a new password; changes no system state.")]
    [CmdLetBinding()] [OutputType([String],[System.Security.SecureString])] Param(
        [Parameter(Mandatory=$false,HelpMessage="The number of characters in the password")][ValidateRange(2,32767)][Int16]$CharacterCount = 16,
        [Parameter(Mandatory=$false,HelpMessage="The number of special characters")][ValidateRange(0,32767)][Int16]$SpecialsCount = 2,
        [Parameter(Mandatory=$false,HelpMessage="Guarantee an uppercase letter, a lowercase letter and a digit")][Switch]$RequireEachClass,
        [Parameter(Mandatory=$false,HelpMessage="Return a SecureString instead of plain text")][Switch]$AsSecureString
    )
    # Determine if the requested special-character count exceeds the password length
    If ($SpecialsCount -gt $CharacterCount) {
        # Count exceeds the length; stop
        throw [System.ArgumentOutOfRangeException]::new("SpecialsCount","SpecialsCount cannot exceed CharacterCount.")
    }
    # Determine if each class is required but there is no room for an uppercase letter, a lowercase letter and a digit
    If ($RequireEachClass -eq $true -And ($CharacterCount - $SpecialsCount) -lt 3) {
        # No room; stop
        throw [System.ArgumentOutOfRangeException]::new("CharacterCount","RequireEachClass needs at least three non-special characters (CharacterCount minus SpecialsCount).")
    }
    # Define the characters allowed in each part of the password
    [Char[]]$AlphanumericCharacters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789".ToCharArray()
    [Char[]]$SpecialCharacters = "!@#$%^&*()-_=+[]{};:,.?/".ToCharArray()
    # Allocate the password buffer and calculate the alphanumeric portion
    [Char[]]$PasswordCharacters = New-Object Char[] $CharacterCount
    [Int32]$AlphanumericCount = $CharacterCount - $SpecialsCount
    # Without -RequireEachClass one attempt always suffices; with it, a password missing a class is rare, and 1000 failures in a row means the generator is broken
    [Int32]$Attempts = 0
    # Create a cryptographically secure random-number generator
    $Generator = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    Try {
        Do {
            $Attempts++
            # Determine if too many attempts have failed
            If ($Attempts -gt 1000) {
                # Generator is not producing every class; stop
                throw [System.InvalidOperationException]::new("New-OZOSecurePassword could not generate a password with every character class in 1000 attempts.")
            }
            # Fill the buffer with the requested number of alphanumeric characters
            For ($Index = 0; $Index -lt $AlphanumericCount; $Index++) {
                $RandomIndex = Get-OZOSecureRandomIndex -UpperBound $AlphanumericCharacters.Length -Generator $Generator
                $PasswordCharacters[$Index] = $AlphanumericCharacters[$RandomIndex]
            }
            # Fill the remaining positions with special characters
            For ($Index = $AlphanumericCount; $Index -lt $CharacterCount; $Index++) {
                $RandomIndex = Get-OZOSecureRandomIndex -UpperBound $SpecialCharacters.Length -Generator $Generator
                $PasswordCharacters[$Index] = $SpecialCharacters[$RandomIndex]
            }
            # Shuffle all characters so special characters are not grouped at the end
            For ($Index = $CharacterCount - 1; $Index -gt 0; $Index--) {
                $RandomIndex = Get-OZOSecureRandomIndex -UpperBound ($Index + 1) -Generator $Generator
                $Character = $PasswordCharacters[$Index]
                $PasswordCharacters[$Index] = $PasswordCharacters[$RandomIndex]
                $PasswordCharacters[$RandomIndex] = $Character
            }
        } While ($RequireEachClass -eq $true -And -Not (@($PasswordCharacters | Where-Object { $_ -cmatch '[A-Z]' }).Count -gt 0 -And @($PasswordCharacters | Where-Object { $_ -cmatch '[a-z]' }).Count -gt 0 -And @($PasswordCharacters | Where-Object { $_ -cmatch '[0-9]' }).Count -gt 0))
        # Determine if a SecureString was requested
        If ($AsSecureString -eq $true) {
            # SecureString requested; build it character by character, so no plain-text string is created
            $SecurePassword = New-Object System.Security.SecureString
            ForEach ($Character in $PasswordCharacters) { $SecurePassword.AppendChar($Character) }
            $SecurePassword.MakeReadOnly()
            return $SecurePassword
        }
        # Return the generated password as plain text
        return (-join $PasswordCharacters)
    } Finally {
        # Overwrite the character buffer and dispose of the random-number generator
        [Array]::Clear($PasswordCharacters,0,$PasswordCharacters.Length)
        $Generator.Dispose()
    }
}

# Private helper (not exported): returns True if a TCP connection to the computer and port succeeds within the timeout
Function Test-OZOTcpPort {
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true)][String]$ComputerName,
        [Parameter(Mandatory=$true)][ValidateRange(1,65535)][Int32]$Port,
        [Parameter(Mandatory=$false)][ValidateRange(1,600000)][Int32]$TimeoutMilliseconds = 5000
    )
    # Create a TCP client
    $Client = New-Object System.Net.Sockets.TcpClient
    Try {
        # Start connecting, and wait up to the timeout; Wait throws when the connection fails
        $Task = $Client.ConnectAsync($ComputerName,$Port)
        # Determine if the connection finished within the timeout
        If ($Task.Wait($TimeoutMilliseconds) -eq $true) {
            # Connection finished; return whether it succeeded
            return $Client.Connected
        }
        # Connection timed out
        Write-Verbose -Message "Connecting to '$ComputerName' on port $Port timed out after $TimeoutMilliseconds ms."
        return $false
    } Catch [System.AggregateException],[System.Net.Sockets.SocketException],[System.ArgumentException] {
        # Connection failed, the name did not resolve, or the name was not valid
        Write-Verbose -Message "Connecting to '$ComputerName' on port $Port failed: $($_.Exception.Message)"
        return $false
    } Finally {
        # Close the connection
        $Client.Dispose()
    }
}

Function Send-OZOMail {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Sends an email message through an SMTP relay. By default the relay is anonymous and unencrypted, on port 25. Returns True on success. Returns False and writes an error if the server is unreachable, an attachment path is missing, or SMTP sending fails. Invalid addresses and other setup errors are reported as terminating errors.

        Encryption and authentication are opt-in. -UseSsl uses STARTTLS: the connection starts unencrypted and is upgraded before any message or credential is sent; if the server doesn't offer STARTTLS, or its certificate isn't trusted, nothing is sent and the function returns False. Implicit TLS (SMTPS, usually port 465) is not supported, because System.Net.Mail.SmtpClient cannot use it; use port 587 or 25 with -UseSsl instead. -Credential requires -UseSsl, so a password is never sent unencrypted. The credential is never written to any output stream.
        .PARAMETER To
        A comma-separated list of message recipients. You must supply at least one recipient. You may supply a simple email address e.g., "noreply@onezeroone.dev" or you can use the "One Zero One Noreply <noreply@onezeroone.dev>" syntax for "prettier" headers.
        .PARAMETER Cc
        A comma-separated list of additional recipients. Addresses may be formatted as described in the "To" parameter.
        .PARAMETER Bcc
        A comma-separated list of additional [hidden] recipients. Addresses may be formatted as described in the "To" parameter.
        .PARAMETER From
        The message sender. Addresses may be formatted as described in the "To" parameter.
        .PARAMETER Subject
        The message subject.
        .PARAMETER Body
        The message body.
        .PARAMETER Attachments
        A list of file paths to attach. A missing file causes the function to return False and write an error; inaccessible files can produce a terminating error.
        .PARAMETER MailServer
        The SMTP relay server to use.
        .PARAMETER Port
        The SMTP port. Defaults to 25. With -UseSsl, use a port that offers STARTTLS (usually 587 or 25), not 465.
        .PARAMETER UseSsl
        Encrypts the connection with STARTTLS before sending. Fails, sending nothing, if the server doesn't offer STARTTLS or its certificate isn't trusted.
        .PARAMETER Credential
        The user name and password for SMTP authentication. Requires -UseSsl.
        .PARAMETER BodyAsHtml
        Sends the body as HTML instead of plain text.
        .OUTPUTS
        System.Boolean
        .EXAMPLE
        Send-OZOMail -To "OZO Info <info@onezeroone.dev>" -From "OZO Noreply <noreply@onezeroone.dev>" -Subject "Test" -Body "This is a test." -MailServer "smtp.onezeroone.dev"
        .EXAMPLE
        Send-OZOMail -To "info@onezeroone.dev" -From "noreply@onezeroone.dev" -Subject "Test" -Body "<p>This is a test.</p>" -BodyAsHtml -MailServer "smtp.onezeroone.dev" -Port 587 -UseSsl -Credential (Get-Credential)
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Send-OZOMail.md
    #>
    [CmdLetBinding()] [OutputType([Boolean])] Param(
        [Parameter(Mandatory=$true,HelpMessage="A list of message recipients")][Array]$To,
        [Parameter(Mandatory=$false,HelpMessage="A list of additional recipients")][Array]$Cc = $null,
        [Parameter(Mandatory=$false,HelpMessage="A list of additional [hidden] recipients")][Array]$Bcc = $null,
        [Parameter(Mandatory=$true,HelpMessage="The message sender")][String]$From,
        [Parameter(Mandatory=$true,HelpMessage="The message subject")][String]$Subject,
        [Parameter(Mandatory=$true,HelpMessage="The message body.")][String]$Body,
        [Parameter(Mandatory=$false,HelpMessage="A list of files to attach")][Array]$Attachments = $null,
        [Parameter(Mandatory=$true,HelpMessage="The SMTP relay server to use")][String]$MailServer,
        [Parameter(Mandatory=$false,HelpMessage="The SMTP port")][ValidateRange(1,65535)][Int32]$Port = 25,
        [Parameter(Mandatory=$false,HelpMessage="Encrypt the connection with STARTTLS")][Switch]$UseSsl,
        [Parameter(Mandatory=$false,HelpMessage="The SMTP user name and password; requires UseSsl")][ValidateNotNull()][PSCredential]$Credential,
        [Parameter(Mandatory=$false,HelpMessage="Send the body as HTML")][Switch]$BodyAsHtml
    )
    # Determine if a credential was supplied without encryption
    If ($PSBoundParameters.ContainsKey("Credential") -And $UseSsl -eq $false) {
        # Credential without encryption; refuse, so a password is never sent in clear text
        throw [System.ArgumentException]::new("Send-OZOMail sends a credential only over an encrypted connection; add -UseSsl.","Credential")
    }
    # Determine if implicit TLS was probably intended
    If ($UseSsl -eq $true -And $Port -eq 465) {
        # Port 465 expects implicit TLS, which SmtpClient cannot use; warn, and carry on in case the server offers STARTTLS there
        Write-Warning -Message "Port 465 usually expects implicit TLS, which Send-OZOMail doesn't support; -UseSsl uses STARTTLS. Use port 587 or 25 if sending fails."
    }
    # Initialize disposable objects for cleanup
    $ozoMail = $null
    $ozoSMTP = $null
    # Determine whether the SMTP server is reachable
    If ((Test-OZOTcpPort -ComputerName $MailServer -Port $Port) -eq $false) {
        # Unable to reach the SMTP server
        Write-Error -Message "Unable to connect to SMTP server '$MailServer' on port $Port." -Category ConnectionError -TargetObject $MailServer
        return $false
    }
    Try {
        # Construct a mail message object
        $ozoMail = New-Object Net.Mail.MailMessage
        # Add the To recipients
        ForEach ($Recipient in $To) { $ozoMail.To.Add($Recipient) }
        # Add the From sender, subject, and body
        $ozoMail.From = $From
        $ozoMail.Subject = $Subject
        $ozoMail.Body = $Body
        $ozoMail.IsBodyHtml = ($BodyAsHtml -eq $true)
        # Add the Cc and Bcc recipients, if supplied
        If ($null -ne $Cc) { ForEach ($Recipient in $Cc) { $ozoMail.CC.Add($Recipient) } }
        If ($null -ne $Bcc) { ForEach ($Recipient in $Bcc) { $ozoMail.Bcc.Add($Recipient) } }
        # Add the attachments, if supplied
        If ($null -ne $Attachments) {
            ForEach ($Path in $Attachments) {
                # Determine if the attachment path does not identify a file
                If (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
                    # Path is not a file; report it and stop
                    Write-Error -Message "Attachment file '$Path' was not found." -Category ObjectNotFound -TargetObject $Path
                    return $false
                }
                # Resolve the file path and attach the file
                $ResolvedPath = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
                $ozoMail.Attachments.Add((New-Object Net.Mail.Attachment($ResolvedPath)))
            }
        }
        # Establish an SMTP connection
        $ozoSMTP = New-Object Net.Mail.SmtpClient($MailServer,$Port)
        # Use STARTTLS if requested
        $ozoSMTP.EnableSsl = ($UseSsl -eq $true)
        # Determine if a credential was supplied
        If ($PSBoundParameters.ContainsKey("Credential")) {
            # Credential supplied; hand it to the client, which uses it only after STARTTLS has succeeded
            $ozoSMTP.Credentials = $Credential.GetNetworkCredential()
        }
        Write-Verbose -Message "Sending through '$MailServer' on port $Port (STARTTLS: $($UseSsl -eq $true); authenticated: $($PSBoundParameters.ContainsKey('Credential')))."
        # Attempt to send the message
        Try {
            $ozoSMTP.Send($ozoMail)
            # Return success
            return $true
        } Catch [System.Net.Mail.SmtpException] {
            # Report SMTP send failures
            Write-Error -ErrorRecord $_
            return $false
        } Catch [System.InvalidOperationException] {
            # Report invalid SMTP operation failures
            Write-Error -ErrorRecord $_
            return $false
        }
    } Finally {
        # Dispose of the SMTP client and message, including any attachments
        If ($null -ne $ozoSMTP) { $ozoSMTP.Dispose() }
        If ($null -ne $ozoMail) { $ozoMail.Dispose() }
    }
}

Function Test-OZOLocalAdministrator {
    <#
        .SYNOPSIS
        See description.
        .DESCRIPTION
        Returns True if the current session is running as an elevated local administrator and otherwise False. It checks the current access token, not group membership: under User Account Control, a member of Administrators in a session that isn't elevated ("Run as administrator") gets False.
        .EXAMPLE
        Test-OZOLocalAdministrator
        True
        .OUTPUTS
        System.Boolean
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Test-OZOLocalAdministrator.md
    #>
    # Parameters; none, and no CmdletBinding, so stray arguments are ignored as they always have been (callers such as "Test-OZOLocalAdministrator -eq $true" rely on it)
    [OutputType([Boolean])] Param()
    # Return
    return (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

Export-ModuleMember -Function `
    Get-OZO64BitPowerShell,
    Get-OZO8601Date,
    Get-OZOHostname,
    Get-OZONumberIsOdd,
    Get-OZOSecureRandomIndex,
    Get-OZOUserInteractive,
    Get-OZOYesNo,
    New-OZOSecurePassword,
    Send-OZOMail,
    Test-OZOLocalAdministrator
