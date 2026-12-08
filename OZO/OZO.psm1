# Copyright (C) 2024-2026 Andy Lievertz
# This module is free software, released under the GNU General Public License,
# version 2 only (GPL-2.0-only). It comes with no warranty, to the extent permitted
# by law; see sections 11 and 12 of the licence:
# https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
# SPDX-License-Identifier: GPL-2.0-only

# Report uninitialised variables, missing properties and other mistakes in this module's own code
Set-StrictMode -Version Latest

# FUNCTIONS
# Get-OZO64BitPowerShell function
Function Get-OZO64BitPowerShell {
    <#
        .SYNOPSIS
        Tests whether the PowerShell process is 64-bit.
        .DESCRIPTION
        The Get-OZO64BitPowerShell function returns True if the current PowerShell process is 64-bit and False if it is 32-bit.
        .EXAMPLE
        Get-OZO64BitPowerShell
        This command returns True in a 64-bit PowerShell process, such as the default PowerShell on 64-bit Windows.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Boolean. The function returns True if the process is 64-bit and otherwise False.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZO64BitPowerShell.md
        .NOTES
        This function doesn't support the common parameters, and it ignores any arguments, as earlier versions did.
    #>

    # Parameters; none, and no CmdletBinding, so stray arguments are ignored as they always have been
    [OutputType([Boolean])] Param()
    # Return whether the process is 64-bit
    return [System.Environment]::Is64BitProcess
}

# Get-OZO8601Date function
Function Get-OZO8601Date {
    <#
        .SYNOPSIS
        Gets the current local date, and optionally the time, as an ISO 8601-style string.
        .DESCRIPTION
        The Get-OZO8601Date function returns the current local date as a sortable string, such as 20250215, and optionally adds hyphens, the local time, or both. Time values don't include a time-zone offset. The result always uses the Gregorian calendar and the separators shown in the examples, whatever the current culture.
        .PARAMETER Pretty
        Indicates that the function adds hyphens to the date and, with the Time parameter, a space and colons to the time, for a more readable string.
        .PARAMETER Time
        Indicates that the function adds the local time, in 24-hour form, to the date.
        .EXAMPLE
        Get-OZO8601Date
        This command returns the date in the form yyyyMMdd, such as 20250215.
        .EXAMPLE
        Get-OZO8601Date -Pretty
        This command returns the date in the form yyyy-MM-dd, such as 2025-02-15.
        .EXAMPLE
        Get-OZO8601Date -Time
        This command returns the date and time in the form yyyyMMddHHmmss, such as 20250215171532.
        .EXAMPLE
        Get-OZO8601Date -Pretty -Time
        This command returns the date and time in the form yyyy-MM-dd HH:mm:ss, such as 2025-02-15 17:15:32.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.String. The function returns the date, or the date and time, as a string.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZO8601Date.md
        .NOTES
        With Pretty and Time, the date and time are separated by a space rather than the letter T of strict ISO 8601.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param(
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the function adds hyphens to the date and, with the Time parameter, a space and colons to the time, for a more readable string.")][Switch]$Pretty,
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the function adds the local time, in 24-hour form, to the date.")][Switch]$Time
    )
    # Get the datetime object for the current date and time
    [DateTime]$dateTime = (Get-Date)
    # Format with the invariant culture, so the calendar and the time separator never follow the current culture
    [System.Globalization.CultureInfo]$Invariant = [System.Globalization.CultureInfo]::InvariantCulture
    # Determine if Pretty and Time were specified
    If ($Pretty -eq $true -And $Time -eq $true) {
        # Pretty and Time were specified; return the readable date and time
        return $dateTime.ToString("yyyy-MM-dd HH:mm:ss",$Invariant)
    # ElseIf determine if only Pretty was specified
    } ElseIf ($Pretty -eq $true -And $Time -eq $false) {
        # Only Pretty was specified; return the readable date
        return $dateTime.ToString("yyyy-MM-dd",$Invariant)
    # ElseIf determine if only Time was specified
    } ElseIf ($Pretty -eq $false -And $Time -eq $true) {
        # Only Time was specified; return the compact date and time
        return $dateTime.ToString("yyyyMMddHHmmss",$Invariant)
    } Else {
        # Neither Pretty nor Time was specified; return the compact date
        return $dateTime.ToString("yyyyMMdd",$Invariant)
    }
}

# Get-OZOHostname function
Function Get-OZOHostname {
    <#
        .SYNOPSIS
        Gets the host name from a fully qualified domain name, or the local computer name.
        .DESCRIPTION
        The Get-OZOHostname function returns the host name part of a fully qualified domain name (FQDN): the text before the first dot. If you omit the FQDN, or it is empty, the function returns the local computer's NetBIOS name, from the COMPUTERNAME environment variable.
        .PARAMETER FQDN
        Specifies the fully qualified domain name (FQDN) to take the host name from. If you omit it, the function returns the local computer name.
        .EXAMPLE
        Get-OZOHostname -FQDN "example.contoso.com"
        This command returns example.
        .EXAMPLE
        Get-OZOHostname
        This command returns the local computer's NetBIOS name, such as DESKTOP-OZO80202.
        .EXAMPLE
        "web1.contoso.com","web2.contoso.com" | Get-OZOHostname
        This command returns web1 and web2.
        .INPUTS
        System.String. You can pipe a fully qualified domain name to this function.
        .OUTPUTS
        System.String. The function returns one host name for each FQDN.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOHostname.md
        .NOTES
        The function doesn't check that the FQDN is valid or look it up in DNS; an IP address such as 10.1.2.3 returns 10.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param (
        [Parameter(Mandatory=$false,HelpMessage="Specifies the fully qualified domain name (FQDN) to take the host name from. If you omit it, the function returns the local computer name.",ValueFromPipeline=$true)][String]$FQDN
    )
    # Process each FQDN supplied through the pipeline
    Process {
        # Determine if FQDN is null or empty
        If ([String]::IsNullOrEmpty($FQDN)) {
            # FQDN is null or empty; return the local NetBIOS computer name
            $Env:COMPUTERNAME
        } Else {
            # FQDN is not null or empty; return the text before the first dot
            ($FQDN -Split "\.",2)[0]
        }
    }
}

# Get-OZONumberIsOdd function
Function Get-OZONumberIsOdd {
    <#
        .SYNOPSIS
        Tests whether a number is odd.
        .DESCRIPTION
        The Get-OZONumberIsOdd function returns True if a number is odd and False if it is even. It accepts numbers from the pipeline and returns one result for each.
        .PARAMETER Number
        Specifies the number to test. A number that isn't whole is rounded to the nearest integer first.
        .EXAMPLE
        Get-OZONumberIsOdd -Number 5
        This command returns True.
        .EXAMPLE
        Get-OZONumberIsOdd -Number 4
        This command returns False.
        .EXAMPLE
        1,2,3 | Get-OZONumberIsOdd
        This command returns True, False and True.
        .INPUTS
        System.Int32. You can pipe numbers to this function.
        .OUTPUTS
        System.Boolean. The function returns True for each odd number and False for each even number.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZONumberIsOdd.md
        .NOTES
        The number is converted to a 32-bit integer, and a value halfway between two integers is rounded to the even one: 3.5 becomes 4 and 2.5 becomes 2, so both return False. Negative odd numbers return True.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the number to test. A number that isn't whole is rounded to the nearest integer first.",ValueFromPipeline=$true)][Int32]$Number
    )
    # Process each number supplied through the pipeline
    Process {
        # Return True if the remainder after dividing by 2 is not zero
        [Boolean]($Number%2)
    }
}

# Test-OZOHostNonInteractive function; private helper, not exported, that returns True if the host's own arguments include -NonInteractive
Function Test-OZOHostNonInteractive {
    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true)][AllowEmptyCollection()][AllowEmptyString()][String[]]$ArgumentList
    )
    # Host parameters, from "pwsh -?" (about_Pwsh) and "powershell.exe -?" (about_PowerShell_exe): each name maps to its shortest accepted abbreviation, because both hosts accept any prefix of a name that is at least that long; the alias lists hold the short names that are not prefixes
    # Set the parameters that start a script or command; everything after them belongs to the script or command
    [Hashtable]$StopParameters = @{ "file" = "f"; "command" = "c"; "encodedcommand" = "e"; "commandwithargs" = "commandwithargs" }
    [String[]]$StopAliases = @("ec","cwa")
    # Set the parameters that take a value in the next argument, which must not be mistaken for a script path; -Version takes a value in Windows PowerShell and is a switch that exits at once in PowerShell 7
    [Hashtable]$ValueParameters = @{ "configurationfile" = "configurationfile"; "configurationname" = "config"; "custompipename" = "custompipename"; "encodedarguments" = "encodeda"; "executionpolicy" = "ex"; "inputformat" = "inp"; "outputformat" = "o"; "psconsolefile" = "psconsolefile"; "settingsfile" = "settings"; "version" = "v"; "windowstyle" = "w"; "workingdirectory" = "wo" }
    [String[]]$ValueAliases = @("ea","ep","if","of","wd")
    # Iterate over the arguments; stop at the first one that starts a script or command
    For ([Int32]$Index = 0; $Index -lt $ArgumentList.Count; $Index++) {
        # Get the current argument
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
            # Parameter is -NonInteractive; return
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
    # Return; no host parameter was -NonInteractive
    return $false
}

# Get-OZOUserInteractive function
Function Get-OZOUserInteractive {
    <#
        .SYNOPSIS
        Tests whether the PowerShell session is user-interactive.
        .DESCRIPTION
        The Get-OZOUserInteractive function returns True if the PowerShell session can prompt the user and otherwise False. A session isn't user-interactive when the process isn't interactive, such as a service or a scheduled task that runs whether or not a user is logged on, or when PowerShell was started with the NonInteractive parameter, where prompts such as Read-Host fail. Only the host's own parameters count: -NonInteractive after -File, -Command or a script path belongs to the script or command and is ignored.
        .EXAMPLE
        Get-OZOUserInteractive
        This command returns True in a PowerShell console window.
        .EXAMPLE
        If (Get-OZOUserInteractive) { $Answer = Get-OZOYesNo } Else { $Answer = "n" }
        This command prompts for an answer only when the session can prompt, and otherwise uses n.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Boolean. The function returns True if the session is user-interactive and otherwise False.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOUserInteractive.md
        .NOTES
        The function recognises -NonInteractive and any abbreviation of it down to -noni, including after host parameters that take a value, such as -ExecutionPolicy Bypass. Before version 1.9.0, it returned True in a session started with -NonInteractive. This function doesn't support the common parameters, and it ignores any arguments, as earlier versions did.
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
    # Return; the session is user-interactive
    return $true
}

# Get-OZOYesNo function
Function Get-OZOYesNo {
    <#
        .SYNOPSIS
        Prompts the user for a yes or no answer.
        .DESCRIPTION
        The Get-OZOYesNo function shows the prompt (Y/N) and waits for an answer. It ignores empty or whitespace-only input and any answer that doesn't start with y or n, and asks again. It returns the first letter of the answer in lower case, so Yes returns y.
        .EXAMPLE
        Get-OZOYesNo
        This command shows the prompt (Y/N): and returns y when the user types y or Yes.
        .EXAMPLE
        If ((Get-OZOYesNo) -eq "y") { Write-Output "Continuing." }
        This command continues only when the user answers yes.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.String. The function returns y or n.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOYesNo.md
        .NOTES
        Any answer whose first non-whitespace letter is y or n counts, so yellow returns y. When standard input is redirected and ends before a valid answer, the function throws a System.IO.EndOfStreamException; before version 1.9.0 it asked again forever. In a session started with -NonInteractive, it throws the error that Read-Host throws; use Get-OZOUserInteractive to check first. This function doesn't support the common parameters, and it ignores any arguments, as earlier versions did.
    #>

    # Parameters; none, and no CmdletBinding, so stray arguments are ignored as they always have been
    [OutputType([String])] Param()
    # Control variable
    [String] $Response = $null
    # Prompt until the response is y or n
    Do {
        # Prompt for a response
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
            # Response is not empty; keep its first non-whitespace character in lower case
            $Response = $InputResponse.Trim().Substring(0,1).ToLowerInvariant()
        }
    } Until ($Response -eq "y" -Or $Response -eq "n")
    # Return the validated response
    return $Response
}

# Get-OZOSecureRandomIndex function
Function Get-OZOSecureRandomIndex {
    <#
        .SYNOPSIS
        Gets a cryptographically secure random integer from zero up to, but not including, an upper bound.
        .DESCRIPTION
        The Get-OZOSecureRandomIndex function returns an unbiased, cryptographically secure random integer from zero up to, but not including, the upper bound you specify. It reads 32-bit values from the generator you supply and discards any value at or above the largest multiple of the upper bound, so every result is equally likely (there is no modulo bias). New-OZOSecurePassword uses it to pick each character.
        .PARAMETER UpperBound
        Specifies the exclusive upper bound for the returned integer, from 1 to 32767.
        .PARAMETER Generator
        Specifies the System.Security.Cryptography.RandomNumberGenerator object that supplies the random bytes. The caller creates it and disposes of it.
        .EXAMPLE
        $Generator = [System.Security.Cryptography.RandomNumberGenerator]::Create(); Get-OZOSecureRandomIndex -UpperBound 10 -Generator $Generator; $Generator.Dispose()
        This command creates a generator, returns a random integer from 0 to 9, such as 4, and then disposes of the generator.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Int32. The function returns an integer from zero to one less than UpperBound.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOSecureRandomIndex.md
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Int32])] Param(
        [Parameter(Mandatory=$true,HelpMessage="Specifies the exclusive upper bound for the returned integer, from 1 to 32767.")][ValidateRange(1,32767)][Int32]$UpperBound,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the System.Security.Cryptography.RandomNumberGenerator object that supplies the random bytes. The caller creates it and disposes of it.")][System.Security.Cryptography.RandomNumberGenerator]$Generator
    )
    # Allocate bytes for an unsigned 32-bit random value
    [Byte[]]$Bytes = New-Object Byte[] 4
    # Find the largest multiple of the upper bound within the 32-bit range, to avoid modulo bias
    [UInt64]$Range = 4294967296
    [UInt64]$Bound = $UpperBound
    [UInt64]$Limit = $Range - ($Range % $Bound)
    # Draw values until one falls below that limit
    Do {
        # Read four random bytes as an unsigned 32-bit value
        $Generator.GetBytes($Bytes)
        [UInt64]$Value = [BitConverter]::ToUInt32($Bytes,0)
    } While ($Value -ge $Limit)
    # Return an index within the requested upper bound
    return [Int32]($Value % $Bound)
}

# New-OZOSecurePassword function
Function New-OZOSecurePassword {
    <#
        .SYNOPSIS
        Generates a random password.
        .DESCRIPTION
        The New-OZOSecurePassword function returns a randomly generated password with the length and number of special characters you specify. By default, it returns the password as a plain-text string; with AsSecureString, it returns a read-only SecureString instead. Characters are drawn with a cryptographically secure random-number generator: letters and digits from A-Z, a-z and 0-9, and special characters from !@#$%^&*()-_=+[]{};:,.?/ in random positions.
        .PARAMETER CharacterCount
        Specifies the number of characters in the password, from 2 to 32767. The default is 16.
        .PARAMETER SpecialsCount
        Specifies the number of special characters in the password, from 0 to CharacterCount. The default is 2.
        .PARAMETER RequireEachClass
        Indicates that the password contains at least one uppercase letter, one lowercase letter and one digit. It needs at least three characters that aren't special characters.
        .PARAMETER AsSecureString
        Indicates that the function returns the password as a read-only SecureString instead of plain text.
        .EXAMPLE
        (New-OZOSecurePassword).Length
        This command generates a password with the default settings and returns its length, 16.
        .EXAMPLE
        (New-OZOSecurePassword -CharacterCount 64 -SpecialsCount 16).Length
        This command generates a 64-character password with 16 special characters and returns its length, 64.
        .EXAMPLE
        New-OZOSecurePassword -CharacterCount 20 -RequireEachClass -AsSecureString
        This command generates a 20-character password with at least one uppercase letter, one lowercase letter and one digit, and returns it as a SecureString.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.String. By default, the function returns the password as plain text.
        .OUTPUTS
        System.Security.SecureString. With AsSecureString, the function returns a read-only SecureString.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/New-OZOSecurePassword.md
        .NOTES
        Without RequireEachClass, a password can lack a character class: about 6 percent of 16-character passwords with no special characters have no digit. With RequireEachClass, a password that lacks a class is discarded and generated again, so every acceptable password stays equally likely; the password then meets the character requirement of the Active Directory password complexity rule (three of its five character categories), but that rule also rejects a password containing the user's account name or full name, and the minimum length is a separate policy. If SpecialsCount is greater than CharacterCount, or RequireEachClass leaves fewer than three other characters, the function throws a System.ArgumentOutOfRangeException.
    #>

    # Suppress the ShouldProcess warning; the function returns a new password and changes no system state
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Returns a new password; changes no system state.")]
    # Parameters
    [CmdLetBinding()] [OutputType([String],[System.Security.SecureString])] Param(
        [Parameter(Mandatory=$false,HelpMessage="Specifies the number of characters in the password, from 2 to 32767. The default is 16.")][ValidateRange(2,32767)][Int16]$CharacterCount = 16,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the number of special characters in the password, from 0 to CharacterCount. The default is 2.")][ValidateRange(0,32767)][Int16]$SpecialsCount = 2,
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the password contains at least one uppercase letter, one lowercase letter and one digit. It needs at least three characters that aren't special characters.")][Switch]$RequireEachClass,
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the function returns the password as a read-only SecureString instead of plain text.")][Switch]$AsSecureString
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
    # Count attempts; without -RequireEachClass one attempt always suffices, and with it 1000 failures in a row means the generator is broken
    [Int32]$Attempts = 0
    # Create a cryptographically secure random-number generator
    $Generator = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    # Try to generate the password, always clearing the buffer and disposing of the generator afterwards
    Try {
        # Generate passwords until one has every required character class
        Do {
            # Count this attempt
            $Attempts++
            # Determine if too many attempts have failed
            If ($Attempts -gt 1000) {
                # Generator is not producing every class; stop
                throw [System.InvalidOperationException]::new("New-OZOSecurePassword could not generate a password with every character class in 1000 attempts.")
            }
            # Iterate over the alphanumeric positions; fill each with a random letter or digit
            For ($Index = 0; $Index -lt $AlphanumericCount; $Index++) {
                $RandomIndex = Get-OZOSecureRandomIndex -UpperBound $AlphanumericCharacters.Length -Generator $Generator
                $PasswordCharacters[$Index] = $AlphanumericCharacters[$RandomIndex]
            }
            # Iterate over the remaining positions; fill each with a random special character
            For ($Index = $AlphanumericCount; $Index -lt $CharacterCount; $Index++) {
                $RandomIndex = Get-OZOSecureRandomIndex -UpperBound $SpecialCharacters.Length -Generator $Generator
                $PasswordCharacters[$Index] = $SpecialCharacters[$RandomIndex]
            }
            # Iterate over the positions from the end; swap each with a random position at or before it (a Fisher-Yates shuffle), so special characters are not grouped at the end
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
            # Iterate over the password characters; append each to the SecureString
            ForEach ($Character in $PasswordCharacters) { $SecurePassword.AppendChar($Character) }
            # Make the SecureString read-only
            $SecurePassword.MakeReadOnly()
            # Success; return the SecureString
            return $SecurePassword
        }
        # Success; return the generated password as plain text
        return (-join $PasswordCharacters)
    } Finally {
        # Overwrite the character buffer and dispose of the random-number generator
        [Array]::Clear($PasswordCharacters,0,$PasswordCharacters.Length)
        $Generator.Dispose()
    }
}

# Test-OZOTcpPort function; private helper, not exported, that returns True if a TCP connection to the computer and port succeeds within the timeout
Function Test-OZOTcpPort {
    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true)][String]$ComputerName,
        [Parameter(Mandatory=$true)][ValidateRange(1,65535)][Int32]$Port,
        [Parameter(Mandatory=$false)][ValidateRange(1,600000)][Int32]$TimeoutMilliseconds = 5000
    )
    # Create a TCP client
    $Client = New-Object System.Net.Sockets.TcpClient
    # Try to connect within the timeout
    Try {
        # Start connecting, and wait up to the timeout; Wait throws when the connection fails
        $Task = $Client.ConnectAsync($ComputerName,$Port)
        # Determine if the connection finished within the timeout
        If ($Task.Wait($TimeoutMilliseconds) -eq $true) {
            # Connection finished; return whether it succeeded
            return $Client.Connected
        }
        # Connection timed out; log it and return
        Write-Verbose -Message "Connecting to '$ComputerName' on port $Port timed out after $TimeoutMilliseconds ms."
        return $false
    } Catch [System.AggregateException],[System.Net.Sockets.SocketException],[System.ArgumentException] {
        # Failure; the connection failed, the name did not resolve, or the name was not valid, so log it and return
        Write-Verbose -Message "Connecting to '$ComputerName' on port $Port failed: $($_.Exception.Message)"
        return $false
    } Finally {
        # Close the connection
        $Client.Dispose()
    }
}

# Send-OZOMail function
Function Send-OZOMail {
    <#
        .SYNOPSIS
        Sends an email message through an SMTP server.
        .DESCRIPTION
        The Send-OZOMail function sends an email message through an SMTP relay server and returns True on success. By default, it connects on port 25 without encryption or authentication, so the message and its addresses cross the network unencrypted. Encryption and authentication are opt-in: UseSsl encrypts the connection with STARTTLS, and Credential authenticates to the server, but only over an encrypted connection.

        If the server can't be reached within about 5 seconds, an attachment file is missing, or the server refuses or fails the message, the function writes an error and returns False. Invalid addresses and other setup errors are terminating errors.
        .PARAMETER To
        Specifies the recipients, as an array of email addresses or a comma-separated string. Each address can be plain, such as noreply@onezeroone.dev, or include a display name, such as One Zero One Noreply <noreply@onezeroone.dev>.
        .PARAMETER Cc
        Specifies additional recipients, in the same forms as To.
        .PARAMETER Bcc
        Specifies hidden recipients, in the same forms as To. Other recipients don't see these addresses.
        .PARAMETER From
        Specifies the sender's email address, in the same forms as To.
        .PARAMETER Subject
        Specifies the subject of the message.
        .PARAMETER Body
        Specifies the body of the message, as plain text unless you use BodyAsHtml.
        .PARAMETER Attachments
        Specifies the paths of files to attach. If a file is missing, the function sends nothing, writes an error and returns False.
        .PARAMETER MailServer
        Specifies the name or IP address of the SMTP server that relays the message.
        .PARAMETER Port
        Specifies the SMTP port. The default is 25. With UseSsl, use a port that offers STARTTLS, usually 587 or 25, not 465.
        .PARAMETER UseSsl
        Indicates that the connection is encrypted with STARTTLS before anything is sent. If the server doesn't offer STARTTLS or its certificate isn't trusted, nothing is sent and the function returns False.
        .PARAMETER Credential
        Specifies the user name and password for SMTP authentication. Requires UseSsl, so the password is never sent unencrypted.
        .PARAMETER BodyAsHtml
        Indicates that the body is HTML rather than plain text.
        .PARAMETER AllowCustomCertificateValidation
        Allows Credential with UseSsl even when the session has replaced certificate checking with [System.Net.ServicePointManager]::ServerCertificateValidationCallback. Without this switch, the function refuses to send a credential in that case and throws a System.InvalidOperationException before it connects to anything: a callback such as { $true } accepts any certificate, so an attacker on the network could read the password. Use it only when you know what the callback checks.
        .EXAMPLE
        Send-OZOMail -To "OZO Info <info@onezeroone.dev>" -From "OZO Noreply <noreply@onezeroone.dev>" -Subject "Test" -Body "This is a test." -MailServer "smtp.onezeroone.dev"
        This command sends a plain-text message through an anonymous, unencrypted relay on port 25, and returns True when the server accepts it.
        .EXAMPLE
        Send-OZOMail -To "info@onezeroone.dev" -From "noreply@onezeroone.dev" -Subject "Test" -Body "<p>This is a test.</p>" -BodyAsHtml -MailServer "smtp.onezeroone.dev" -Port 587 -UseSsl -Credential (Get-Credential)
        This command prompts for a user name and password, then sends an HTML message on port 587 over a connection encrypted with STARTTLS, authenticating with that credential.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Boolean. The function returns True if the server accepted the message and otherwise False.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Send-OZOMail.md
        .NOTES
        Implicit TLS (SMTPS, usually on port 465) isn't supported, because System.Net.Mail.SmtpClient can't use it; with UseSsl on port 465, the function warns and tries STARTTLS. On port 465 the SMTP timeout is 15 seconds instead of 100, so a server that waits for implicit TLS fails quickly. SmtpClient checks the server's certificate with [System.Net.ServicePointManager]::ServerCertificateValidationCallback when the session has set one (some scripts set it to { $true } to accept any certificate); with UseSsl, the function then warns, and with Credential it throws a System.InvalidOperationException unless AllowCustomCertificateValidation is given. It never changes the callback, which belongs to the whole session. Credential without UseSsl is refused with a System.ArgumentException, before any connection is made. A null Credential, or the empty credential [PSCredential]::Empty, is refused with a parameter-validation error (ParameterArgumentValidationError), also before any connection, and never prompts; a user name alone, such as -Credential "ozo-user", makes PowerShell prompt for the password, as in other commands, so unattended scripts should pass a PSCredential object. The credential is never written to any output stream; the verbose message says only whether the connection is authenticated.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param(
        [Parameter(Mandatory=$true,HelpMessage="Specifies the recipients, as an array of email addresses or a comma-separated string. Each address can be plain, such as noreply@onezeroone.dev, or include a display name, such as One Zero One Noreply <noreply@onezeroone.dev>.")][Array]$To,
        [Parameter(Mandatory=$false,HelpMessage="Specifies additional recipients, in the same forms as To.")][Array]$Cc = $null,
        [Parameter(Mandatory=$false,HelpMessage="Specifies hidden recipients, in the same forms as To. Other recipients don't see these addresses.")][Array]$Bcc = $null,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the sender's email address, in the same forms as To.")][String]$From,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the subject of the message.")][String]$Subject,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the body of the message, as plain text unless you use BodyAsHtml.")][String]$Body,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the paths of files to attach. If a file is missing, the function sends nothing, writes an error and returns False.")][Array]$Attachments = $null,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the name or IP address of the SMTP server that relays the message.")][String]$MailServer,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the SMTP port. The default is 25. With UseSsl, use a port that offers STARTTLS, usually 587 or 25, not 465.")][ValidateRange(1,65535)][Int32]$Port = 25,
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the connection is encrypted with STARTTLS before anything is sent. If the server doesn't offer STARTTLS or its certificate isn't trusted, nothing is sent and the function returns False.")][Switch]$UseSsl,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the user name and password for SMTP authentication. Requires UseSsl, so the password is never sent unencrypted.")][PSCredential]$Credential,
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the body is HTML rather than plain text.")][Switch]$BodyAsHtml,
        [Parameter(Mandatory=$false,HelpMessage="Allows Credential with UseSsl even when the session has replaced certificate checking with [System.Net.ServicePointManager]::ServerCertificateValidationCallback. Without this switch, the function refuses to send a credential in that case and throws a System.InvalidOperationException before it connects to anything: a callback such as { `$true } accepts any certificate, so an attacker on the network could read the password. Use it only when you know what the callback checks.")][Switch]$AllowCustomCertificateValidation
    )
    # Determine if a null credential was supplied; checked here, not with [ValidateNotNull()], which makes PowerShell prompt for a credential instead (a prompt that never returns in a headless Windows PowerShell 5.1)
    If ($PSBoundParameters.ContainsKey("Credential") -And $null -eq $Credential) {
        # Null credential; refuse before connecting, with the error ID and message that parameter validation gives
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.Management.Automation.ParameterBindingException]::new("Cannot validate argument on parameter 'Credential'. The argument is null. Provide a valid value for the argument, and then try running the command again.",[System.ArgumentNullException]::new("Credential")),"ParameterArgumentValidationError",[System.Management.Automation.ErrorCategory]::InvalidData,$null))
    }
    # Determine if the empty credential ([PSCredential]::Empty, the only PSCredential with no user name) was supplied; it has no password to authenticate with
    If ($PSBoundParameters.ContainsKey("Credential") -And [String]::IsNullOrEmpty($Credential.UserName)) {
        # Empty credential; refuse before connecting, with the same error ID as a null credential
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.Management.Automation.ParameterBindingException]::new("Cannot validate argument on parameter 'Credential'. The argument is an empty credential ([PSCredential]::Empty). Provide a valid value for the argument, and then try running the command again.",[System.ArgumentException]::new("The credential has no user name or password.","Credential")),"ParameterArgumentValidationError",[System.Management.Automation.ErrorCategory]::InvalidData,$null))
    }
    # Determine if a credential was supplied without encryption
    If ($PSBoundParameters.ContainsKey("Credential") -And $UseSsl -eq $false) {
        # Credential without encryption; refuse, so a password is never sent in clear text
        throw [System.ArgumentException]::new("Send-OZOMail sends a credential only over an encrypted connection; add -UseSsl.","Credential")
    }
    # Determine if STARTTLS is requested while the session has replaced certificate checking; SmtpClient then trusts whatever the callback accepts
    If ($UseSsl -eq $true -And $null -ne [System.Net.ServicePointManager]::ServerCertificateValidationCallback) {
        # Determine if a credential would be sent without the caller accepting the custom check
        If ($PSBoundParameters.ContainsKey("Credential") -And $AllowCustomCertificateValidation -eq $false) {
            # Credential at risk; refuse before connecting, leaving the session's callback as it is
            throw [System.InvalidOperationException]::new("Send-OZOMail won't send a credential while [System.Net.ServicePointManager]::ServerCertificateValidationCallback replaces certificate checking in this session; it may accept any certificate. Remove the callback, or add -AllowCustomCertificateValidation if you trust what it checks.")
        }
        # Warn that certificate checking is not the system's own
        Write-Warning -Message "The session's ServerCertificateValidationCallback replaces certificate checking, so STARTTLS trusts whatever it accepts; the connection may not be protected against interception."
    }
    # Determine if implicit TLS was probably intended
    If ($UseSsl -eq $true -And $Port -eq 465) {
        # Port 465 expects implicit TLS, which SmtpClient cannot use; warn, and carry on in case the server offers STARTTLS there
        Write-Warning -Message "Port 465 usually expects implicit TLS, which Send-OZOMail doesn't support; -UseSsl uses STARTTLS. Use port 587 or 25 if sending fails."
    }
    # Initialize disposable objects for cleanup
    $ozoMail = $null
    $ozoSMTP = $null
    # Determine if the SMTP server is unreachable
    If ((Test-OZOTcpPort -ComputerName $MailServer -Port $Port) -eq $false) {
        # SMTP server is unreachable; report it and return
        Write-Error -Message "Unable to connect to SMTP server '$MailServer' on port $Port." -Category ConnectionError -TargetObject $MailServer
        return $false
    }
    # Try to build and send the message, always disposing of the client and message afterwards
    Try {
        # Construct a mail message object
        $ozoMail = New-Object Net.Mail.MailMessage
        # Iterate over the To recipients; add each to the message
        ForEach ($Recipient in $To) { $ozoMail.To.Add($Recipient) }
        # Set the sender, subject and body, and whether the body is HTML
        $ozoMail.From = $From
        $ozoMail.Subject = $Subject
        $ozoMail.Body = $Body
        $ozoMail.IsBodyHtml = ($BodyAsHtml -eq $true)
        # Determine if Cc recipients were supplied; add each to the message
        If ($null -ne $Cc) { ForEach ($Recipient in $Cc) { $ozoMail.CC.Add($Recipient) } }
        # Determine if Bcc recipients were supplied; add each to the message
        If ($null -ne $Bcc) { ForEach ($Recipient in $Bcc) { $ozoMail.Bcc.Add($Recipient) } }
        # Determine if attachments were supplied
        If ($null -ne $Attachments) {
            # Attachments were supplied; iterate over the paths
            ForEach ($Path in $Attachments) {
                # Determine if the attachment path does not identify a file
                If (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
                    # Path is not a file; report it and return
                    Write-Error -Message "Attachment file '$Path' was not found." -Category ObjectNotFound -TargetObject $Path
                    return $false
                }
                # Resolve the file path and attach the file
                $ResolvedPath = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
                $ozoMail.Attachments.Add((New-Object Net.Mail.Attachment($ResolvedPath)))
            }
        }
        # Create the SMTP client for the server and port
        $ozoSMTP = New-Object Net.Mail.SmtpClient($MailServer,$Port)
        # Use STARTTLS if requested
        $ozoSMTP.EnableSsl = ($UseSsl -eq $true)
        # Determine if the port is 465, where a server usually waits for implicit TLS and the default 100-second timeout would only delay the failure
        If ($Port -eq 465) {
            # Port 465; fail within 15 seconds instead
            $ozoSMTP.Timeout = 15000
        }
        # Determine if a credential was supplied
        If ($PSBoundParameters.ContainsKey("Credential")) {
            # Credential supplied; hand it to the client, which uses it only after STARTTLS has succeeded
            $ozoSMTP.Credentials = $Credential.GetNetworkCredential()
        }
        # Log the connection settings; never the credential itself
        Write-Verbose -Message "Sending through '$MailServer' on port $Port (STARTTLS: $($UseSsl -eq $true); authenticated: $($PSBoundParameters.ContainsKey('Credential')))."
        # Try to send the message
        Try {
            $ozoSMTP.Send($ozoMail)
            # Success; return
            return $true
        } Catch [System.Net.Mail.SmtpException] {
            # Failure; report the SMTP error and return
            Write-Error -ErrorRecord $_
            return $false
        } Catch [System.InvalidOperationException] {
            # Failure; report the invalid SMTP operation and return
            Write-Error -ErrorRecord $_
            return $false
        } Catch [System.Security.Authentication.AuthenticationException] {
            # Failure; STARTTLS failed, for example because the server's certificate isn't trusted, so nothing was sent; report it and return
            Write-Error -ErrorRecord $_
            return $false
        }
    } Finally {
        # Dispose of the SMTP client and message, including any attachments
        If ($null -ne $ozoSMTP) { $ozoSMTP.Dispose() }
        If ($null -ne $ozoMail) { $ozoMail.Dispose() }
    }
}

# Test-OZOLocalAdministrator function
Function Test-OZOLocalAdministrator {
    <#
        .SYNOPSIS
        Tests whether the session is running as an elevated local administrator.
        .DESCRIPTION
        The Test-OZOLocalAdministrator function returns True if the current PowerShell session is running as an elevated local administrator and otherwise False. It checks the session's access token, not group membership: under User Account Control (UAC), a member of the Administrators group gets False until they start PowerShell with Run as administrator.
        .EXAMPLE
        Test-OZOLocalAdministrator
        This command returns True in a PowerShell session started with Run as administrator.
        .EXAMPLE
        If (-not (Test-OZOLocalAdministrator)) { throw "Run this script as administrator." }
        This command stops a script that isn't running elevated.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Boolean. The function returns True if the session is elevated as a local administrator and otherwise False.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Test-OZOLocalAdministrator.md
        .NOTES
        This function doesn't support the common parameters, and it ignores any arguments, as earlier versions did.
    #>

    # Parameters; none, and no CmdletBinding, so stray arguments are ignored as they always have been (callers such as "Test-OZOLocalAdministrator -eq $true" rely on it)
    [OutputType([Boolean])] Param()
    # Return whether the session's access token is in the Administrators role, which is True only when elevated
    return (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Export the public functions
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
