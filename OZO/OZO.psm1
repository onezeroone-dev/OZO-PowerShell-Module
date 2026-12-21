# Copyright (C) 2024-2026 Andy Lievertz
# This module is free software, released under the GNU General Public License,
# version 3 only (GPL-3.0-only). It comes with no warranty, to the extent permitted
# by law; see sections 15 and 16 of the licence:
# https://www.gnu.org/licenses/gpl-3.0.html
# SPDX-License-Identifier: GPL-3.0-only

# Report uninitialised variables, missing properties and other mistakes in this module's own code
Set-StrictMode -Version Latest

# FUNCTIONS
# ConvertTo-OZOQuotedArgument function
Function ConvertTo-OZOQuotedArgument {
    <#
        .SYNOPSIS
        Quotes a command-line argument so that a Windows program reads it back unchanged.
        .DESCRIPTION
        The ConvertTo-OZOQuotedArgument function returns the argument in double quotes, escaped by the rules that CommandLineToArgvW, the Microsoft C runtime and .NET use to split a command line into arguments: the backslashes before a double quote are doubled and the quote is escaped with a backslash, and the backslashes at the end are doubled so they don't escape the closing quote. Other backslashes are left alone. Join the quoted arguments with spaces to build a command line for Invoke-OZOProcess or System.Diagnostics.ProcessStartInfo.
        .PARAMETER Value
        Specifies the argument to quote. An empty string is quoted as "". The argument can't contain a NUL character.
        .EXAMPLE
        ConvertTo-OZOQuotedArgument -Value 'C:\Program Files\Example\'
        This command returns "C:\Program Files\Example\\", so the trailing backslash doesn't escape the closing quote.
        .EXAMPLE
        'Say "hi"', 'plain' | ConvertTo-OZOQuotedArgument
        This command returns "Say \"hi\"" and "plain".
        .INPUTS
        System.String. You can pipe arguments to this function.
        .OUTPUTS
        System.String. The function returns each argument quoted.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/ConvertTo-OZOQuotedArgument.md
        .NOTES
        The quoting suits programs that split their command line by these rules, such as powershell.exe, pwsh.exe and most programs built with Microsoft C or .NET. It doesn't protect an argument from cmd.exe, which gives characters such as & | < > ^ and % their own meanings: never pass the result to cmd.exe /c. Quoting keeps an argument whole, but the program still decides what the argument means; for example, powershell.exe -File reads an argument that starts with a dash as a parameter name.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the argument to quote. An empty string is quoted as `"`". The argument can't contain a NUL character.",ValueFromPipeline=$true)][AllowEmptyString()][ValidatePattern('^[^\x00]*\z')][String]$Value
    )
    # Process each argument supplied through the pipeline
    Process {
        # Double the backslashes before each double quote, and escape the quote
        [String]$Escaped = [Regex]::Replace($Value,'(\\*)"',{ Param($Found) $Found.Groups[1].Value + $Found.Groups[1].Value + '\"' })
        # Double the backslashes at the very end, so they don't escape the closing quote; \z, because $ also matches before a final newline
        $Escaped = [Regex]::Replace($Escaped,'(\\+)\z',{ Param($Found) $Found.Groups[1].Value + $Found.Groups[1].Value })
        # Return the quoted argument
        ('"' + $Escaped + '"')
    }
}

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

# Test-OZOWindowsPlatform function; private
Function Test-OZOWindowsPlatform {
    <#
        .SYNOPSIS
        Tests whether the operating system is Windows. Private: the Windows-only functions call it, and the tests mock it.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param ()
    # Return whether the operating system is Windows
    return ([System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT)
}

# Get-OZOPlatformError function; private
Function Get-OZOPlatformError {
    <#
        .SYNOPSIS
        Returns the error record that a Windows-only function throws on another operating system. Private.
        .PARAMETER CommandName
        Specifies the name of the function that runs only on Windows.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([System.Management.Automation.ErrorRecord])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the name of the function that runs only on Windows.")][ValidateNotNullOrEmpty()][String]$CommandName
    )
    # Return the error record
    return [System.Management.Automation.ErrorRecord]::new([System.PlatformNotSupportedException]::new($CommandName + " runs only on Windows."),"OZOWindowsOnly",[System.Management.Automation.ErrorCategory]::NotImplemented,$null)
}

# Test-OZOSidFormat function; private
Function Test-OZOSidFormat {
    <#
        .SYNOPSIS
        Tests whether text is a security identifier made only of S-1- and digits and hyphens, so that it is safe in a CIM or WMI filter. Private.
        .PARAMETER Sid
        Specifies the text to test. It can be empty or $null.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the text to test.")][AllowNull()][AllowEmptyString()][String]$Sid
    )
    # Return whether the whole text is S-1- followed only by digits and hyphens; \A and \z, because $ would also accept a line feed at the end
    return ($Sid -match '\AS-1-[0-9-]+\z')
}

# Get-OZODesktopUserSid function
Function Get-OZODesktopUserSid {
    <#
        .SYNOPSIS
        Gets the security identifiers (SIDs) of the accounts that Windows' own File Explorer runs as in this session.
        .DESCRIPTION
        The Get-OZODesktopUserSid function returns the SID of each account that runs Windows' own File Explorer (explorer.exe in the Windows folder) in this process's session, each SID once. An elevated script uses it to find the account signed in to the desktop, which may not be the account running the script. It never guesses: it returns nothing when no File Explorer runs, when the processes can't be listed, or when the owner of any one of them can't be read or isn't a well-formed SID. A program named explorer.exe in another folder is ignored, so it can't pose as the desktop. Each SID is S-1- followed only by digits and hyphens, so it is safe to put in a CIM or WMI filter.
        .EXAMPLE
        $Sids = @(Get-OZODesktopUserSid)
        This command gets the desktop accounts' SIDs as an array. $Sids.Count is 0 when the desktop account is unknown, 1 when it is known, and more than 1 when File Explorer runs as several accounts.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.String. The function returns each SID.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZODesktopUserSid.md
        .NOTES
        Windows only; on another operating system the function throws. Wrap the call in @() to count the SIDs safely under Set-StrictMode. It reads the owners with Invoke-CimMethod with WhatIf and Confirm turned off, because it only reads, and a script run with -WhatIf must find the same account as a real run. When File Explorer runs as several accounts, don't pick one: the SID decides whose files an elevated script trusts. The reason for returning nothing is written to the verbose stream.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param ()
    # Determine if the operating system isn't Windows
    If ((Test-OZOWindowsPlatform) -eq $false) {
        # Operating system isn't Windows; stop
        $PSCmdlet.ThrowTerminatingError((Get-OZOPlatformError -CommandName $MyInvocation.MyCommand.Name))
    }
    # Set up the list of SIDs
    $Sids = [System.Collections.Generic.List[String]]::new()
    # Try to read the owners of this session's File Explorer processes
    Try {
        # Get this session's Id and the path of Windows' own File Explorer; the Windows folder comes from Windows, not from an environment variable
        [Int32]$SessionId = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
        [String]$ExplorerPath = Join-Path -Path ([System.Environment]::GetFolderPath([System.Environment+SpecialFolder]::Windows)) -ChildPath "explorer.exe"
        # Iterate over this session's explorer.exe processes
        ForEach ($Explorer in @(Get-CimInstance -ClassName Win32_Process -Filter ("Name='explorer.exe' AND SessionId=" + $SessionId) -ErrorAction Stop)) {
            # Determine if the program isn't Windows' own File Explorer; Windows reports the path in its own case, such as C:\WINDOWS\Explorer.EXE
            If ([String]::Equals([String](Get-OZOPropertyValue -InputObject $Explorer -Name "ExecutablePath"),$ExplorerPath,[System.StringComparison]::OrdinalIgnoreCase) -eq $false) {
                # Program isn't Windows' own; skip it
                Continue
            }
            # Get the owner, with WhatIf and Confirm off, because this only reads and -WhatIf must find the same account as a real run
            $Owner = Invoke-CimMethod -InputObject $Explorer -MethodName GetOwnerSid -WhatIf:$false -Confirm:$false -ErrorAction Stop
            [String]$Sid = Get-OZOPropertyValue -InputObject $Owner -Name "Sid"
            # Determine if the owner couldn't be read, or isn't a well-formed SID
            If ($null -eq $Owner -Or [String](Get-OZOPropertyValue -InputObject $Owner -Name "ReturnValue") -ne "0" -Or (Test-OZOSidFormat -Sid $Sid) -eq $false) {
                # Owner couldn't be read or isn't a well-formed SID; the desktop account is unknown, so return nothing rather than guess
                Write-Verbose -Message "Unable to read the owner of a File Explorer process, so the desktop account is unknown."
                return
            }
            # Determine if the SID isn't in the list yet
            If ($Sids.Contains($Sid) -eq $false) {
                # SID is new; keep it
                $Sids.Add($Sid)
            }
        }
        # Success
    } Catch {
        # Failure; the desktop account is unknown, so return nothing rather than guess
        Write-Verbose -Message ("Unable to read the owners of File Explorer, so the desktop account is unknown: " + $_.Exception.Message)
        return
    }
    # Return the SIDs
    $Sids.ToArray()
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

# Test-OZORegistryKeyPresent function; private
Function Test-OZORegistryKeyPresent {
    <#
        .SYNOPSIS
        Returns True when a registry key exists. Private: Get-OZOPendingReboot calls it, and the tests mock it.
        .PARAMETER Path
        Specifies the key, such as HKLM:\SOFTWARE\Example.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the key.")][ValidateNotNullOrEmpty()][String]$Path
    )
    # Return whether the key exists
    return (Test-Path -LiteralPath $Path -PathType Container)
}

# Get-OZORegistryValueData function; private
Function Get-OZORegistryValueData {
    <#
        .SYNOPSIS
        Returns a registry value's data, or $null when the key or the value doesn't exist; throws when the key can't be read. Private: Get-OZOPendingReboot calls it, and the tests mock it.
        .PARAMETER Path
        Specifies the key, such as HKLM:\SOFTWARE\Example.
        .PARAMETER Name
        Specifies the value's name.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Object])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the key.")][ValidateNotNullOrEmpty()][String]$Path,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the value's name.")][ValidateNotNullOrEmpty()][String]$Name
    )
    # Determine if the key doesn't exist
    If ((Test-Path -LiteralPath $Path -PathType Container) -eq $false) {
        # Key doesn't exist; return nothing
        return $null
    }
    # Return the value's data; GetValue returns $null for a value that doesn't exist
    return (Get-Item -LiteralPath $Path -ErrorAction Stop).GetValue($Name)
}

# Get-OZOUpdateAgentRebootRequired function; private
Function Get-OZOUpdateAgentRebootRequired {
    <#
        .SYNOPSIS
        Returns whether the Windows Update Agent reports that a restart is needed to finish installing or removing updates; throws when the agent can't be asked. Private: Get-OZOPendingReboot calls it, and the tests mock it.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param ()
    # Return the agent's RebootRequired property
    return [Boolean](New-Object -ComObject "Microsoft.Update.SystemInfo" -ErrorAction Stop).RebootRequired
}

# Get-OZOPendingReboot function
Function Get-OZOPendingReboot {
    <#
        .SYNOPSIS
        Gets whether Windows is waiting for a restart, and the signals that show it.
        .DESCRIPTION
        The Get-OZOPendingReboot function checks three signals that a restart is pending and returns an object with RestartPending, Signals and PendingFileRename. The signals are "Component Based Servicing" (the Component Based Servicing RebootPending key exists), "Windows Update" (the Windows Update Agent reports that a restart is required or, when the agent can't be asked, the Windows Update RebootRequired key exists) and "Computer rename" (the computer's pending name differs from its active name). RestartPending is True when there is at least one signal. PendingFileRename is True when Windows has file operations waiting for a restart (PendingFileRenameOperations); ordinary installers leave these behind, so they aren't counted as a signal. The function only reads, and logs nothing.
        .EXAMPLE
        Get-OZOPendingReboot
        This command returns, for example, RestartPending True, Signals {Windows Update} and PendingFileRename False.
        .EXAMPLE
        @((Get-OZOPendingReboot).Signals | Where-Object { $_ -in "Component Based Servicing","Windows Update" }).Count -gt 0
        This command returns True only for the servicing and update signals, ignoring a pending computer rename.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Management.Automation.PSCustomObject. The function returns an object with RestartPending (Boolean), Signals (String[], empty when there are none) and PendingFileRename (Boolean).
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOPendingReboot.md
        .NOTES
        Windows only; on another operating system the function throws. It also throws when a registry key that exists can't be read. Why the Windows Update Agent couldn't be asked is written to the verbose stream.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([PSCustomObject])] Param ()
    # Determine if the operating system isn't Windows
    If ((Test-OZOWindowsPlatform) -eq $false) {
        # Operating system isn't Windows; stop
        $PSCmdlet.ThrowTerminatingError((Get-OZOPlatformError -CommandName $MyInvocation.MyCommand.Name))
    }
    # Start with no signals
    $Signals = [System.Collections.Generic.List[String]]::new()
    # Determine if Component Based Servicing is waiting for a restart
    If ((Test-OZORegistryKeyPresent -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending") -eq $true) {
        # Component Based Servicing is waiting; add the signal
        $Signals.Add("Component Based Servicing")
    }
    # Try to ask the Windows Update Agent whether a restart is required
    Try {
        # Determine if the agent reports that a restart is required
        If ((Get-OZOUpdateAgentRebootRequired) -eq $true) {
            # Agent reports a restart is required; add the signal
            $Signals.Add("Windows Update")
        }
        # Success
    } Catch {
        # Failure; fall back to the Windows Update registry key
        Write-Verbose -Message ("Unable to ask the Windows Update Agent whether a restart is needed: " + $_.Exception.Message)
        # Determine if the Windows Update key shows that a restart is required
        If ((Test-OZORegistryKeyPresent -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired") -eq $true) {
            # Windows Update key shows a restart is required; add the signal
            $Signals.Add("Windows Update")
        }
    }
    # Get the active and the pending computer name
    [String]$ActiveName = Get-OZORegistryValueData -Path "HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName" -Name "ComputerName"
    [String]$PendingName = Get-OZORegistryValueData -Path "HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName" -Name "ComputerName"
    # Determine if a computer rename is pending; the names are compared without regard to case
    If ([String]::IsNullOrEmpty($ActiveName) -eq $false -And [String]::IsNullOrEmpty($PendingName) -eq $false -And $ActiveName -ne $PendingName) {
        # Computer rename is pending; add the signal
        $Signals.Add("Computer rename")
    }
    # Get whether file operations are waiting for a restart; an empty value, or one holding only empty strings, means none
    [Boolean]$PendingFileRename = (@(Get-OZORegistryValueData -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager" -Name "PendingFileRenameOperations" | Where-Object { [String]::IsNullOrEmpty($_) -eq $false }).Count -gt 0)
    # Return the result
    return [PSCustomObject]@{ RestartPending = ($Signals.Count -gt 0); Signals = [String[]]$Signals.ToArray(); PendingFileRename = $PendingFileRename }
}

# Get-OZOPropertyValue function
Function Get-OZOPropertyValue {
    <#
        .SYNOPSIS
        Gets the value of an object's property, or $null when the object or the property doesn't exist.
        .DESCRIPTION
        The Get-OZOPropertyValue function returns the value of the named property of an object, without failing under Set-StrictMode when the property is missing. It returns $null when the object is $null or has no property with that name. A collection value is returned whole, as one object, so a property that holds one item or none still holds an array. It can be called from a class method in a script that requires this module.
        .PARAMETER InputObject
        Specifies the object. It can be $null.
        .PARAMETER Name
        Specifies the property's name. The name isn't case-sensitive.
        .EXAMPLE
        Get-OZOPropertyValue -InputObject (Get-CimInstance -ClassName Win32_OperatingSystem) -Name "Caption"
        This command returns the operating system's name, such as Microsoft Windows 11 Pro.
        .EXAMPLE
        Get-OZOPropertyValue -InputObject ([PSCustomObject]@{ Name = "x" }) -Name "Missing"
        This command returns $null, even under Set-StrictMode -Version Latest.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Object. The function returns the property's value, or $null.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOPropertyValue.md
        .NOTES
        It reads properties, not keys: for a hashtable, Name names a property of the hashtable itself, such as Count, and a key is not found. A computed property whose getter throws also returns $null, because PowerShell hides errors from property getters, so $null can mean an error as well as a missing property.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Object])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the object. It can be `$null.")][AllowNull()][Object]$InputObject,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the property's name. The name isn't case-sensitive.")][ValidateNotNullOrEmpty()][String]$Name
    )
    # Determine if there is no object
    If ($null -eq $InputObject) {
        # No object; return nothing
        return $null
    }
    # Get the property
    $Property = $InputObject.PSObject.Properties[$Name]
    # Determine if the property doesn't exist
    If ($null -eq $Property) {
        # Property doesn't exist; return nothing
        return $null
    }
    # Return the property's value whole, without enumerating a collection, as a class method's return does
    $PSCmdlet.WriteObject($Property.Value,$false)
}

# Get-OZORelaunchArgument function
Function Get-OZORelaunchArgument {
    <#
        .SYNOPSIS
        Builds the command line that runs a script again in Windows PowerShell with the same parameters.
        .DESCRIPTION
        The Get-OZORelaunchArgument function returns the arguments for powershell.exe that run a script again: -NoProfile, -ExecutionPolicy Bypass (or this session's policy, with InheritExecutionPolicy), -NonInteractive when this host was started with it, then -File with the script path, quoted. It passes on each parameter named in ValueName that the script was given, as -Name:"value" with the value quoted so the child reads it back unchanged (an empty value is passed as -Name ""). It then passes on each switch named in SwitchName, and the common switches WhatIf, Confirm, Verbose and Debug, when it is set; a switch that isn't given, or is given as false, is left out. Invoke-OZO64BitRelaunch uses it.
        .PARAMETER ScriptPath
        Specifies the full path of the script.
        .PARAMETER BoundParameters
        Specifies the script's $PSBoundParameters.
        .PARAMETER HostArgument
        Specifies this host's command-line arguments, used to find -NonInteractive. The default is [Environment]::GetCommandLineArgs(). A first item that isn't a parameter, such as the path of powershell.exe, is skipped.
        .PARAMETER SwitchName
        Specifies the names of the script's switch parameters to pass on, in order. WhatIf, Confirm, Verbose and Debug are always passed on when set, after these.
        .PARAMETER ValueName
        Specifies the names of the script's string parameters to pass on, in order, before the switches. Each value must be a single string, not a collection.
        .PARAMETER InheritExecutionPolicy
        Indicates that the function passes on this session's effective execution policy (Get-ExecutionPolicy) instead of Bypass, or no -ExecutionPolicy at all when it is Undefined. Use it when the script runs under a policy such as AllSigned that is set on the command line or by local policy rather than Group Policy: with Bypass, the child would run the script file without checking its signature again, so anyone who could change the file between the two starts could run unsigned code with the script's rights. Without it, the child gets -ExecutionPolicy Bypass, as the scripts' own copies of this code gave it. Group Policy settings for the execution policy override the command line either way.
        .EXAMPLE
        Get-OZORelaunchArgument -ScriptPath "C:\Scripts\x.ps1" -BoundParameters @{ Reboot = [Switch]$true; Name = "Lab PC" } -SwitchName "Reboot" -ValueName "Name" -HostArgument @()
        This command returns -NoProfile -ExecutionPolicy Bypass -File "C:\Scripts\x.ps1" -Name:"Lab PC" -Reboot.
        .EXAMPLE
        Get-OZORelaunchArgument -ScriptPath "C:\Scripts\x.ps1" -BoundParameters @{} -HostArgument @() -InheritExecutionPolicy
        In a session whose effective policy is AllSigned, this command returns -NoProfile -ExecutionPolicy AllSigned -File "C:\Scripts\x.ps1".
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.String. The function returns the arguments as one command line.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZORelaunchArgument.md
        .NOTES
        Values use the -Name:"value" form because powershell.exe -File reads a separate argument that starts with a dash as a parameter name, not a value. Parameter names are matched without regard to case. Don't pass secrets as values: a command line can be read by other processes and recorded by process-creation auditing. A switch given as -Confirm:$false isn't passed on, so the child uses its own default.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the full path of the script.")][ValidateNotNullOrEmpty()][String]$ScriptPath,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the script's `$PSBoundParameters.")][AllowEmptyCollection()][Hashtable]$BoundParameters,
        [Parameter(Mandatory=$false,HelpMessage="Specifies this host's command-line arguments, used to find -NonInteractive.")][AllowEmptyCollection()][AllowEmptyString()][String[]]$HostArgument = [System.Environment]::GetCommandLineArgs(),
        [Parameter(Mandatory=$false,HelpMessage="Specifies the names of the script's switch parameters to pass on.")][AllowEmptyCollection()][ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*\z')][String[]]$SwitchName = @(),
        [Parameter(Mandatory=$false,HelpMessage="Specifies the names of the script's string parameters to pass on.")][AllowEmptyCollection()][ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*\z')][String[]]$ValueName = @(),
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the function passes on this session's effective execution policy instead of Bypass.")][Switch]$InheritExecutionPolicy
    )
    # Copy the bound parameters into a literal hashtable, which ignores case, because a hashtable converted from $PSBoundParameters may not
    [Hashtable]$Bound = @{}
    ForEach ($Key in @($BoundParameters.Keys)) { $Bound[[String]$Key] = $BoundParameters[$Key] }
    # Start with -NoProfile, so the child loads no profile
    [System.Collections.Generic.List[String]]$Arguments = @("-NoProfile")
    # Determine if the caller asked to pass on this session's effective execution policy
    If ($InheritExecutionPolicy -eq $true) {
        # Caller asked to pass it on; get the effective policy
        [String]$Policy = [String](Get-ExecutionPolicy)
        # Determine if the policy is set, because Undefined isn't a value the host accepts
        If ($Policy -ne "Undefined") {
            # Policy is set; pass it on, so the child checks the script as this session did
            $Arguments.Add("-ExecutionPolicy")
            $Arguments.Add($Policy)
        }
    } Else {
        # Caller didn't ask; the operator already chose to run this file, so the relaunch bypasses only the process-level policy for the same file
        $Arguments.Add("-ExecutionPolicy")
        $Arguments.Add("Bypass")
    }
    # Get the host's arguments; skip the first if it isn't a parameter, because it's the executable path
    [String[]]$HostParameters = @($HostArgument | Where-Object { $null -ne $_ })
    # Determine if the first argument is the executable path
    If ($HostParameters.Count -gt 0 -And $HostParameters[0] -notmatch '^(-|/)') {
        # First argument is the executable path; skip it
        $HostParameters = @($HostParameters | Select-Object -Skip 1)
    }
    # Determine if this host was started with -NonInteractive
    If ((Test-OZOHostNonInteractive -ArgumentList $HostParameters) -eq $true) {
        # Host was started with -NonInteractive; pass it on
        $Arguments.Add("-NonInteractive")
    }
    # Add the script path, quoted
    $Arguments.Add("-File")
    $Arguments.Add((ConvertTo-OZOQuotedArgument -Value $ScriptPath))
    # Iterate over the string parameters to pass on
    ForEach ($Name in @($ValueName)) {
        # Determine if the parameter was given
        If ($Bound.ContainsKey($Name) -eq $true) {
            # Parameter was given; get its value
            $Value = $Bound[$Name]
            # Determine if the value is a collection, which can't be passed on as one string
            If ($Value -is [System.Collections.IEnumerable] -And $Value -isnot [String]) {
                # Value is a collection; stop
                throw [System.ArgumentException]::new(("The value of parameter " + $Name + " is a collection; only a single string can be passed on."),"BoundParameters")
            }
            [String]$Text = [String]$Value
            # Determine if the value is empty, which the -Name:"" form would drop
            If ($Text.Length -eq 0) {
                # Value is empty; pass it as a separate argument
                $Arguments.Add("-" + $Name)
                $Arguments.Add('""')
            } Else {
                # Value isn't empty; attach it, so a value that starts with a dash isn't read as a parameter name
                $Arguments.Add("-" + $Name + ":" + (ConvertTo-OZOQuotedArgument -Value $Text))
            }
        }
    }
    # Set up the switch names already seen, without regard to case
    $Seen = New-Object -TypeName 'System.Collections.Generic.HashSet[String]' -ArgumentList ([System.StringComparer]::OrdinalIgnoreCase)
    # Iterate over the switches to pass on, then the common switches, once each
    ForEach ($Name in (@($SwitchName) + @("WhatIf","Confirm","Verbose","Debug"))) {
        # Determine if the switch is new, given and set
        If ($Seen.Add($Name) -eq $true -And $Bound.ContainsKey($Name) -eq $true -And [Boolean]$Bound[$Name] -eq $true) {
            # Switch is set; pass it on
            $Arguments.Add("-" + $Name)
        }
    }
    # Return the arguments as one command line
    return ($Arguments -join " ")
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

# Get-OZOUserDownloadsPath function
Function Get-OZOUserDownloadsPath {
    <#
        .SYNOPSIS
        Gets the Downloads folder in an account's profile, and refuses one that is a link.
        .DESCRIPTION
        The Get-OZOUserDownloadsPath function finds the account's profile folder in Win32_UserProfile by its security identifier (SID) and returns the full path of the Downloads folder in it. It returns nothing when the account has no profile on this computer, the profile can't be read, or there is no Downloads folder (or Downloads is a file). It refuses a Downloads folder that is a link of any kind (a symbolic link, a junction or another reparse point), or that can't be checked for one: it writes a non-terminating error and returns nothing, without looking inside the folder. An elevated script uses it to find the Downloads folder of the account signed in to the desktop (see Get-OZODesktopUserSid); a link in another account's folder could lead anywhere, such as to a system folder or another computer.
        .PARAMETER Sid
        Specifies the account's SID: S-1- followed only by digits and hyphens, so it is safe in the CIM filter.
        .EXAMPLE
        Get-OZOUserDownloadsPath -Sid "S-1-5-21-1004336348-1177238915-682003330-1001"
        This command returns, for example, C:\Users\Alex\Downloads.
        .EXAMPLE
        Get-OZOUserDownloadsPath -Sid $Sid -ErrorAction Stop
        This command throws when the folder is a link, so the script can refuse it with its own message; the error's TargetObject is the folder's path.
        .INPUTS
        System.String. You can pipe SIDs to this function.
        .OUTPUTS
        System.String. The function returns the Downloads folder's full path.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Get-OZOUserDownloadsPath.md
        .NOTES
        Windows only; on another operating system the function throws. The error for a link has the ID OZODownloadsPathIsLink and the category SecurityError; the error for a folder that can't be checked has the ID OZODownloadsPathUnchecked. Tell a refusal by these IDs: -ErrorVariable also collects errors that the function handles itself, such as a WMI failure, after which it returns nothing. Only the Downloads folder itself is checked, not the profile folder above it, and the check is made once: someone who can change the folder can still replace it with a link afterwards, so check again just before writing anything sensitive. An elevated script shouldn't download straight into this folder (for example with Save-OZODownload -OutFile): the account can replace the folder with a link between the check and the write, or during the download. Download to a folder that only administrators can change, then move the file, checking the folder again just before the move. It uses the Downloads folder in the profile folder, as File Explorer does unless the folder has been moved; a moved Downloads folder isn't followed. Why nothing was returned is written to the verbose stream.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the account's SID.",ValueFromPipeline=$true)][ValidatePattern('\AS-1-[0-9-]+\z')][String]$Sid
    )
    # Check the platform once, before any SID is processed
    Begin {
        # Determine if the operating system isn't Windows
        If ((Test-OZOWindowsPlatform) -eq $false) {
            # Operating system isn't Windows; stop
            $PSCmdlet.ThrowTerminatingError((Get-OZOPlatformError -CommandName $MyInvocation.MyCommand.Name))
        }
    }
    # Process each SID supplied through the pipeline
    Process {
        # Try to find the account's profile; the SID's format makes it safe in the filter
        Try {
            $UserProfiles = @(Get-CimInstance -ClassName Win32_UserProfile -Filter ("SID='" + $Sid + "'") -ErrorAction Stop)
            # Success
        } Catch {
            # Failure; return nothing
            Write-Verbose -Message ("Unable to read the profile of " + $Sid + ": " + $_.Exception.Message)
            return
        }
        # Get the profile folder, if there is a profile
        [String]$ProfilePath = ""
        # Determine if there is a profile
        If ($UserProfiles.Count -gt 0) {
            # There is a profile; get its folder
            $ProfilePath = [String](Get-OZOPropertyValue -InputObject $UserProfiles[0] -Name "LocalPath")
        }
        # Determine if no profile folder was found
        If ([String]::IsNullOrEmpty($ProfilePath) -eq $true) {
            # No profile folder; return nothing
            Write-Verbose -Message ("Found no profile folder for " + $Sid + ".")
            return
        }
        # Set the Downloads folder by joining text, which .NET Framework refuses for a path with characters such as NUL; that is handled below
        [String]$Directory = $ProfilePath.TrimEnd("\") + "\Downloads"
        # Try to read the folder's own attributes; they are a link's own, not its target's, and -1 when nothing is there, so a missing folder raises no exception for -ErrorVariable to collect
        Try {
            [Int32]$Attributes = [Int32]([System.IO.DirectoryInfo]::new($Directory)).Attributes
            # Success
        } Catch {
            # Failure; the attributes can't be read, so it might be a link; refuse it
            Write-Error -Message ("Refusing the Downloads folder '" + $Directory + "' of " + $Sid + ", because it can't be checked for a link: " + $_.Exception.GetBaseException().Message) -Category ReadError -ErrorId "OZODownloadsPathUnchecked" -TargetObject $Directory
            return
        }
        # Determine if nothing is there
        If ($Attributes -eq -1) {
            # Nothing is there; return nothing
            Write-Verbose -Message ("Found no Downloads folder at '" + $Directory + "'.")
            return
        }
        # Determine if the folder is a link of any kind
        If (($Attributes -band [Int32][System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            # Folder is a link; refuse it without looking inside
            Write-Error -Message ("Refusing the Downloads folder '" + $Directory + "' of " + $Sid + ", because it is a link. A link in another account's folder could lead anywhere, such as to a system folder or another computer.") -Category SecurityError -ErrorId "OZODownloadsPathIsLink" -TargetObject $Directory
            return
        }
        # Determine if it isn't a folder
        If (($Attributes -band [Int32][System.IO.FileAttributes]::Directory) -eq 0) {
            # It is a file; return nothing
            Write-Verbose -Message ("'" + $Directory + "' is a file, not a folder.")
            return
        }
        # Return the folder
        $Directory
    }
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

# Invoke-OZO64BitRelaunch function
Function Invoke-OZO64BitRelaunch {
    <#
        .SYNOPSIS
        Runs a script again in 64-bit Windows PowerShell and returns that run's exit code and the messages to log.
        .DESCRIPTION
        The Invoke-OZO64BitRelaunch function runs a script again in 64-bit Windows PowerShell, with the same parameters (see Get-OZORelaunchArgument), waits for it, and returns its exit code. Call it from a script running in 32-bit Windows PowerShell on 64-bit Windows (see Test-OZOWow64Process), where System32 and Program Files point at the 32-bit folders. It starts powershell.exe from Sysnative, which reaches the 64-bit System32 from a 32-bit process, under the Windows folder that [Environment]::GetFolderPath returns. Before it starts the child, it sets the environment variable named by MarkerName to 1 for this process, which the child inherits; it removes the variable again afterwards. A child that is somehow still 32-bit finds the variable and fails, instead of relaunching again.

        The function writes nothing to a log. It returns an object with ExitCode, which is the child's exit code, or 1 when the relaunch can't run, and Messages, each with a Level (Information or Error) and a Text, for the script to log. To log each message as it happens, so it appears in the log before the child's own messages, give MessageAction.
        .PARAMETER ScriptPath
        Specifies the full path of the script, usually $PSCommandPath. It can be empty, which fails with exit code 1.
        .PARAMETER BoundParameters
        Specifies the script's $PSBoundParameters.
        .PARAMETER MarkerName
        Specifies the name of the environment variable that marks the child as a relaunch, such as OZO_EXAMPLE_RELAUNCHED. Use a name unique to the script.
        .PARAMETER SwitchName
        Specifies the names of the script's switch parameters to pass on. WhatIf, Confirm, Verbose and Debug are always passed on when set.
        .PARAMETER ValueName
        Specifies the names of the script's string parameters to pass on.
        .PARAMETER MessageAction
        Specifies a script block to run for each message as it happens, with the level and the text as its two arguments. Its output is discarded, and an error it throws isn't caught. The messages are returned in Messages as well.
        .PARAMETER InheritExecutionPolicy
        Indicates that the function passes on this session's effective execution policy instead of -ExecutionPolicy Bypass (see Get-OZORelaunchArgument). Use it when the script runs under a policy such as AllSigned that isn't set by Group Policy, so the child checks the script's signature again rather than running whatever the file holds by then. Without it, the child runs with Bypass, as the scripts' own copies of this code ran it.
        .EXAMPLE
        If (Test-OZOWow64Process) { $Relaunch = Invoke-OZO64BitRelaunch -ScriptPath $PSCommandPath -BoundParameters $PSBoundParameters -MarkerName "OZO_EXAMPLE_RELAUNCHED" -SwitchName "Reboot" -MessageAction { Param($Level,$Text) Write-OZOLog -Message $Text -Level $Level }; exit $Relaunch.ExitCode }
        This command runs the script again in 64-bit Windows PowerShell when it was started in 32-bit Windows PowerShell on 64-bit Windows, logs each message with the script's own Write-OZOLog function, and exits with the child's exit code.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Management.Automation.PSCustomObject. The function returns an object with ExitCode (System.Int32) and Messages (each with Level and Text).
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Invoke-OZO64BitRelaunch.md
        .NOTES
        For Windows PowerShell 5.1 only: from PowerShell 7 it would start Windows PowerShell, not PowerShell 7. The function doesn't support WhatIf itself, on purpose: it passes WhatIf on to the child, which then reports what it would do. Sysnative exists only for 32-bit processes, so from a 64-bit process the start fails and the function returns exit code 1.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([PSCustomObject])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the full path of the script, usually `$PSCommandPath.")][AllowEmptyString()][String]$ScriptPath,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the script's `$PSBoundParameters.")][AllowEmptyCollection()][Hashtable]$BoundParameters,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the name of the environment variable that marks the child as a relaunch.")][ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*\z')][String]$MarkerName,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the names of the script's switch parameters to pass on.")][AllowEmptyCollection()][ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*\z')][String[]]$SwitchName = @(),
        [Parameter(Mandatory=$false,HelpMessage="Specifies the names of the script's string parameters to pass on.")][AllowEmptyCollection()][ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*\z')][String[]]$ValueName = @(),
        [Parameter(Mandatory=$false,HelpMessage="Specifies a script block to run for each message as it happens, with the level and the text as its arguments.")][ScriptBlock]$MessageAction,
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the function passes on this session's effective execution policy instead of Bypass.")][Switch]$InheritExecutionPolicy
    )
    # Collect the messages for the script to log
    $Messages = New-Object -TypeName 'System.Collections.Generic.List[PSObject]'
    # Get the caller's script block for each message, if any
    [ScriptBlock]$Action = $MessageAction
    # Set a script block that records a message, and passes it to the caller's script block if there is one
    [ScriptBlock]$AddMessage = {
        Param ([String]$Level,[String]$Text)
        # Record the message
        $Messages.Add([PSCustomObject]@{ Level = $Level; Text = $Text })
        # Determine if the caller gave a script block for each message
        If ($null -ne $Action) {
            # Caller gave a script block; run it, discarding its output
            $null = & $Action $Level $Text
        }
    }
    # Determine if this process is already a relaunch
    If ([System.Environment]::GetEnvironmentVariable($MarkerName,"Process") -eq "1") {
        # Process is a relaunch and still 32-bit; return an error
        & $AddMessage "Error" "Still running in 32-bit PowerShell after relaunching; run this script from 64-bit Windows PowerShell."
        return [PSCustomObject]@{ ExitCode = [Int32]1; Messages = $Messages.ToArray() }
    }
    # Determine if there is no script file to run again
    If ([String]::IsNullOrEmpty($ScriptPath) -eq $true -Or (Test-Path -LiteralPath $ScriptPath -PathType Leaf) -eq $false) {
        # There is no script file; return an error
        & $AddMessage "Error" "Running in 32-bit PowerShell on 64-bit Windows, and the script file can't be found to relaunch it; run it from 64-bit Windows PowerShell."
        return [PSCustomObject]@{ ExitCode = [Int32]1; Messages = $Messages.ToArray() }
    }
    # Set the path of 64-bit Windows PowerShell; Sysnative exists only for 32-bit processes, where it reaches the 64-bit System32, and the Windows folder comes from the system rather than %windir%, which the caller's environment could change
    [String]$PowerShell = Join-Path -Path ([System.Environment]::GetFolderPath([System.Environment+SpecialFolder]::Windows)) -ChildPath "Sysnative\WindowsPowerShell\v1.0\powershell.exe"
    # Record that the relaunch is starting
    & $AddMessage "Information" "Running in 32-bit PowerShell on 64-bit Windows; relaunching in 64-bit Windows PowerShell."
    # Mark the child as a relaunch; process scope only, and removed again afterwards
    [System.Environment]::SetEnvironmentVariable($MarkerName,"1","Process")
    # Try to run the script in 64-bit Windows PowerShell
    Try {
        [Int32]$ExitCode = Invoke-OZOProcess -FilePath $PowerShell -Arguments (Get-OZORelaunchArgument -ScriptPath $ScriptPath -BoundParameters $BoundParameters -SwitchName $SwitchName -ValueName $ValueName -InheritExecutionPolicy:$InheritExecutionPolicy) -ErrorAction Stop
        # Success
    } Catch {
        # Failure; return an error
        & $AddMessage "Error" ("Unable to start " + $PowerShell + "; run this script from 64-bit Windows PowerShell. " + $_.Exception.Message)
        return [PSCustomObject]@{ ExitCode = [Int32]1; Messages = $Messages.ToArray() }
    } Finally {
        # Remove the relaunch mark
        [System.Environment]::SetEnvironmentVariable($MarkerName,$null,"Process")
    }
    # Record the child's exit code, and return it
    & $AddMessage "Information" ("64-bit Windows PowerShell finished with exit code " + $ExitCode + ".")
    return [PSCustomObject]@{ ExitCode = $ExitCode; Messages = $Messages.ToArray() }
}

# Private function; returns a working folder as a full path, because a process would resolve a relative path from its own working folder rather than the PowerShell location
Function Resolve-OZOWorkingDirectory {
    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param (
        [Parameter(Mandatory=$true)][String]$WorkingDirectory
    )
    $Folder = Get-Item -LiteralPath $WorkingDirectory -Force -ErrorAction Stop
    # Determine if it isn't a file system folder
    If ($Folder -isnot [System.IO.DirectoryInfo]) {
        # It isn't a folder; stop
        throw [System.ArgumentException]::new(("The working directory is not a folder: " + $WorkingDirectory),"WorkingDirectory")
    }
    # It is a folder; return its full path
    return $Folder.FullName
}

# The type that calls the Windows job object functions; New-OZOProcessJob builds it on first use
$script:OZOProcessJobType = $null
# Private function; creates a Windows job object, which keeps track of every program that a program in it starts, or returns nothing when that isn't possible. Closing its handle stops nothing
Function New-OZOProcessJob {
    # Parameters
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions","",Justification="Private helper that only creates an empty, unnamed job object in memory")]
    [CmdLetBinding()] [OutputType([PSCustomObject])] Param ()
    # Try to create the job object
    Try {
        # Determine if the type hasn't been built since this module was imported
        If ($null -eq $script:OZOProcessJobType) {
            # Type hasn't been built; build it in memory, because in Windows PowerShell 5.1 Add-Type runs a compiler that writes to the temporary folder
            $Assembly = [System.Reflection.Emit.AssemblyBuilder]::DefineDynamicAssembly([System.Reflection.AssemblyName]::new("OZO.ProcessJob"),[System.Reflection.Emit.AssemblyBuilderAccess]::Run)
            $Builder = $Assembly.DefineDynamicModule("OZO.ProcessJob").DefineType("OZO.ProcessJob",[System.Reflection.TypeAttributes]"Public,Abstract,Sealed")
            # SafeWaitHandle closes any kind of Windows handle with CloseHandle, even if this code never gets to dispose of it
            $Functions = @(
                @{ Name = "CreateJobObjectW"; Returns = [Microsoft.Win32.SafeHandles.SafeWaitHandle]; Takes = [Type[]]@([IntPtr],[IntPtr]) }
                @{ Name = "AssignProcessToJobObject"; Returns = [Boolean]; Takes = [Type[]]@([Microsoft.Win32.SafeHandles.SafeWaitHandle],[IntPtr]) }
                @{ Name = "TerminateJobObject"; Returns = [Boolean]; Takes = [Type[]]@([Microsoft.Win32.SafeHandles.SafeWaitHandle],[UInt32]) }
            )
            # Iterate over the Windows functions
            ForEach ($Function in $Functions) {
                $Method = $Builder.DefinePInvokeMethod($Function.Name,"kernel32.dll",[System.Reflection.MethodAttributes]"Public,Static,PinvokeImpl",[System.Reflection.CallingConventions]::Standard,$Function.Returns,$Function.Takes,[System.Runtime.InteropServices.CallingConvention]::Winapi,[System.Runtime.InteropServices.CharSet]::Unicode)
                $Method.SetImplementationFlags([System.Reflection.MethodImplAttributes]::PreserveSig)
            }
            $script:OZOProcessJobType = $Builder.CreateType()
        }
        # Create the job object, with no name and no limits: a program in it can't break away, and closing the handle stops nothing
        $Handle = $script:OZOProcessJobType::CreateJobObjectW([IntPtr]::Zero,[IntPtr]::Zero)
        # Determine if Windows refused
        If ($Handle.IsInvalid -eq $true) {
            # Windows refused; carry on without a job object
            $Handle.Dispose()
            Write-Verbose -Message "Windows didn't create a job object."
            return $null
        }
        # Call the assignment once without a process, which does nothing, so that the real call is quick
        $null = $script:OZOProcessJobType::AssignProcessToJobObject($Handle,[IntPtr]::Zero)
        # Return the job object
        return [PSCustomObject]@{ Type = $script:OZOProcessJobType; Handle = $Handle }
    } Catch {
        # Failure; carry on without a job object
        Write-Verbose -Message ("Unable to create a job object. " + $_.Exception.Message)
        return $null
    }
}

# Private function; stops a process and everything it started. It uses .NET and the job object's ready-made type only, because it also runs while PowerShell is stopping (Ctrl+C)
Function Stop-OZOProcessTree {
    # Parameters
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions","",Justification="Private helper that only stops a program its caller started")]
    [CmdLetBinding()] [OutputType([Void])] Param (
        [Parameter(Mandatory=$true)][System.Diagnostics.Process]$Process,
        [Parameter(Mandatory=$false)][AllowNull()][PSCustomObject]$Job
    )
    # Try to stop the tree with taskkill, by full path; Process.Kill can't stop child processes in Windows PowerShell 5.1. It comes before the job object, because it follows the links from parent to child and so needs the parents alive
    Try {
        $KillInfo = [System.Diagnostics.ProcessStartInfo]::new([System.IO.Path]::Combine([Environment]::GetFolderPath("System"),"taskkill.exe"),("/T /F /PID " + $Process.Id))
        $KillInfo.UseShellExecute = $false
        $KillInfo.CreateNoWindow = $true
        # Redirect its messages without reading them; they are far too short to fill a pipe
        $KillInfo.RedirectStandardOutput = $true
        $KillInfo.RedirectStandardError = $true
        $Killer = [System.Diagnostics.Process]::Start($KillInfo)
        $null = $Killer.WaitForExit(15000)
        $Killer.Dispose()
    } Catch {
        # Failure; carry on, because the program itself is stopped below
        $null = $_
    }
    # Try to stop every program in the job object, including those whose parent has ended, which taskkill can't find
    Try {
        # Determine if there is a job object
        If ($null -ne $Job) {
            # There is a job object; stop its programs
            $null = $Job.Type::TerminateJobObject($Job.Handle,1)
        }
    } Catch {
        # Failure; carry on, because the program itself is stopped below
        $null = $_
    }
    # Try to stop the program itself, in case neither could
    Try {
        # Determine if the program is still running
        If ($Process.WaitForExit(1000) -eq $false) {
            # Program is still running; stop it
            $Process.Kill()
            $null = $Process.WaitForExit(5000)
        }
    } Catch {
        # Failure; the program ended in the meantime, or Windows refused
        $null = $_
    }
}

# Invoke-OZOCapturedProcess function
Function Invoke-OZOCapturedProcess {
    <#
        .SYNOPSIS
        Runs a program without a window, and returns its exit code and output, with an optional time limit.
        .DESCRIPTION
        The Invoke-OZOCapturedProcess function starts a program with System.Diagnostics.ProcessStartInfo, without the shell or a window, waits for it to finish, and returns one object with its exit code, standard output and standard error. It reads both outputs as UTF-8 while the program runs, so a program that writes a lot can't get stuck. The program's standard input is empty, so a program that tries to prompt there reads the end of the input instead of waiting. With TimeoutSeconds, a program that takes too long is stopped, together with every program it started; pressing Ctrl+C stops them too. The function throws when the program can't be started; a failing exit code or a time-out doesn't throw.
        .PARAMETER FilePath
        Specifies the program to start. Give its full path.
        .PARAMETER Arguments
        Specifies the program's command line, quoted as the program expects (see ConvertTo-OZOQuotedArgument). The default is none.
        .PARAMETER WorkingDirectory
        Specifies the folder to start the program in. A relative path is resolved from the current PowerShell location. The default is this process's working folder.
        .PARAMETER Environment
        Specifies environment variables to change for the program only, as a hashtable of names and values. A value of $null removes the variable, and an empty string sets it to nothing. The program inherits every other variable from this process.
        .PARAMETER TimeoutSeconds
        Specifies how many seconds the program may run before it is stopped, up to 2147483. The default, 0, means no limit.
        .EXAMPLE
        $Result = Invoke-OZOCapturedProcess -FilePath "C:\Program Files\Git\cmd\git.exe" -Arguments "ls-remote https://github.com/onezeroone-dev/OZO-PowerShell-Module" -Environment @{ GIT_TERMINAL_PROMPT = "0" } -TimeoutSeconds 60
        This command lists a repository's branches and tags without prompting in the console, for at most a minute. $Result.ExitCode is 0 on success, and $Result.StandardOutput holds the list.
        .EXAMPLE
        Invoke-OZOCapturedProcess -FilePath "C:\Tools\tool.exe" -Arguments (ConvertTo-OZOQuotedArgument -Value "C:\My Files\") -WorkingDirectory "C:\Tools" -Environment @{ TOOL_DEBUG = $null }
        This command runs a tool from its own folder, without the TOOL_DEBUG variable.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Management.Automation.PSCustomObject. The object has the properties ExitCode (Int32, or $null when the program was stopped at the time limit), StandardOutput (String), StandardError (String) and TimedOut (Boolean).
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Invoke-OZOCapturedProcess.md
        .NOTES
        The function doesn't support WhatIf: wrap the call in the script's own ShouldProcess check where the program changes the computer. Give FilePath as a full path: a bare name is looked up in folders such as the current folder, which someone else may be able to write to. The function throws a System.ArgumentException when WorkingDirectory exists but isn't a file system folder, or when an Environment name isn't valid. After a time-out, the outputs hold what was read before the program was stopped. To find every program that the program started, the function runs it in a Windows job object. A program can't leave that job object: a request to break away from it fails. A program that Windows starts on the program's behalf, such as a scheduled task, a service, an elevated program or one started through WMI, isn't stopped. If Windows doesn't allow the job object, a program whose own parent has already ended isn't stopped either. The time limit is for programs you trust. It isn't a security boundary: a program that tries to can start others that aren't stopped. In Windows PowerShell 5.1, if another runspace keeps the console's input encoding locked for more than 10 seconds, the program starts anyway, and its standard input may start with a byte order mark; -Verbose says when this happens. Time spent waiting counts against TimeoutSeconds, so if the wait is longer than the limit, the program is stopped as soon as it starts. When the program ends but one it started keeps running with the same outputs, the function returns after about five seconds with the output so far and leaves that other program running. Both outputs are held in memory, so don't use the function for a program that writes gigabytes. The child inherits this process's PSModulePath, so when starting Windows PowerShell from PowerShell 7, remove it with -Environment @{ PSModulePath = $null }.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([PSCustomObject])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the program to start. Give its full path.")][ValidateNotNullOrEmpty()][String]$FilePath,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the program's command line, quoted as the program expects.")][AllowEmptyString()][String]$Arguments = "",
        [Parameter(Mandatory=$false,HelpMessage="Specifies the folder to start the program in.")][ValidateNotNullOrEmpty()][String]$WorkingDirectory,
        [Parameter(Mandatory=$false,HelpMessage="Specifies environment variables to change for the program only. A null value removes the variable.")][ValidateNotNull()][Hashtable]$Environment = @{},
        [Parameter(Mandatory=$false,HelpMessage="Specifies how many seconds the program may run before it is stopped. 0 means no limit.")][ValidateRange(0,2147483)][Int32]$TimeoutSeconds = 0
    )
    # Start without the shell or a window, with all three standard streams redirected
    $StartInfo = New-Object -TypeName System.Diagnostics.ProcessStartInfo -ArgumentList $FilePath,$Arguments
    $StartInfo.UseShellExecute = $false
    $StartInfo.CreateNoWindow = $true
    $StartInfo.RedirectStandardInput = $true
    $StartInfo.RedirectStandardOutput = $true
    $StartInfo.RedirectStandardError = $true
    $StartInfo.StandardOutputEncoding = [System.Text.UTF8Encoding]::new($false)
    $StartInfo.StandardErrorEncoding = [System.Text.UTF8Encoding]::new($false)
    # Determine if a working folder was given
    If ($PSBoundParameters.ContainsKey("WorkingDirectory") -eq $true) {
        # Working folder was given; start the program in it
        $StartInfo.WorkingDirectory = Resolve-OZOWorkingDirectory -WorkingDirectory $WorkingDirectory
    }
    # Iterate over the environment changes
    ForEach ($Entry in $Environment.GetEnumerator()) {
        [String]$Name = $Entry.Key
        # Determine if the name can't be an environment variable's
        If ($Name -notmatch '^[^=\x00]+\z') {
            # Name isn't valid; stop
            throw [System.ArgumentException]::new(("Not a valid environment variable name: " + $Name),"Environment")
        }
        # Determine if the variable should be removed
        If ($null -eq $Entry.Value) {
            # Variable should be removed
            $StartInfo.EnvironmentVariables.Remove($Name)
        } Else {
            # Variable should be set
            $StartInfo.EnvironmentVariables[$Name] = [String]$Entry.Value
        }
    }
    # How long to keep reading after the program ends, when another program still holds its outputs open
    [Int32]$DrainMilliseconds = 5000
    # How long to wait for another runspace that is replacing the input encoding; it holds the lock only while it starts a program, so waiting longer means that something else holds the lock and may never let go
    [Int32]$LockMilliseconds = 10000
    [Boolean]$Exited = $false
    [Boolean]$TimedOut = $false
    # The clock that starts when the program ends
    $DrainClock = New-Object -TypeName System.Diagnostics.Stopwatch
    # The field in which .NET Framework keeps the console's input encoding; other versions of .NET don't need it
    $EncodingField = $null
    # Determine if this is Windows PowerShell
    If ($PSVersionTable.PSEdition -eq "Desktop") {
        # This is Windows PowerShell; get the field
        $EncodingField = [System.Console].GetField("_inputEncoding",[System.Reflection.BindingFlags]"NonPublic,Static")
    }
    $Encoding = $null
    [Boolean]$Locked = $false
    [Boolean]$Replaced = $false
    $Process = $null
    # Get the job object ready before the program starts, because nothing can be built during Ctrl+C
    $Job = New-OZOProcessJob
    # Start the clock for the time limit, so that waiting for another runspace counts against it
    $Clock = [System.Diagnostics.Stopwatch]::StartNew()
    # Try to start the program and read its outputs until it finishes
    Try {
        # Try to start the program
        Try {
            # Determine if .NET Framework would write the input encoding's byte order mark to the program's standard input as it starts
            If ($null -ne $EncodingField) {
                # It would; use an encoding without one meanwhile, in one runspace at a time. Setting [Console]::InputEncoding instead would change the console, fail without one, and lose input that this process has buffered
                [System.Threading.Monitor]::TryEnter([System.Console],$LockMilliseconds,[Ref]$Locked)
                # Determine if this runspace has the lock
                If ($Locked -eq $true) {
                    # Runspace has the lock; read the original inside it, and replace it
                    $Encoding = $EncodingField.GetValue($null)
                    $Replaced = $true
                    $EncodingField.SetValue($null,[System.Text.UTF8Encoding]::new($false))
                } Else {
                    # Something else still holds the lock; start the program without replacing the input encoding
                    Write-Verbose -Message ("The input encoding was locked for more than " + ($LockMilliseconds / 1000) + " seconds, so the program starts without replacing it, and its standard input may start with a byte order mark.")
                }
            }
            # Start the program; this throws when it can't be started
            $Process = [System.Diagnostics.Process]::Start($StartInfo)
        } Finally {
            # Determine if the input encoding was replaced
            If ($Replaced -eq $true) {
                # Input encoding was replaced; put the original back
                $EncodingField.SetValue($null,$Encoding)
            }
            # Determine if other runspaces are kept waiting
            If ($Locked -eq $true) {
                # Other runspaces are kept waiting; let them go on
                [System.Threading.Monitor]::Exit([System.Console])
            }
        }
        # Determine if there is a job object, but Windows refuses to put the program in it
        If ($null -ne $Job -And $Job.Type::AssignProcessToJobObject($Job.Handle,$Process.Handle) -eq $false) {
            # Windows refuses, or the program has already ended; carry on without the job object
            $Job.Handle.Dispose()
            $Job = $null
            Write-Verbose -Message "The program isn't in a job object, so stopping it can miss a program whose parent has ended."
        }
        # Close standard input, so a prompt reads the end of the input
        $Process.StandardInput.BaseStream.Close()
        # Read both outputs at once; a program blocks when a pipe that nobody reads is full
        $Streams = @(
            ForEach ($Reader in @($Process.StandardOutput,$Process.StandardError)) {
                $Buffer = New-Object -TypeName "System.Char[]" -ArgumentList 8192
                [PSCustomObject]@{ Reader = $Reader; Buffer = $Buffer; Text = (New-Object -TypeName System.Text.StringBuilder); Task = $Reader.ReadAsync($Buffer,0,$Buffer.Length) }
            }
        )
        # Wait in short steps, so that Ctrl+C is noticed
        While ($true) {
            # Get the outputs that are still open
            $Open = @($Streams | Where-Object { $null -ne $_.Task })
            # Determine if any output is still open
            If ($Open.Count -gt 0) {
                # Output is still open; wait for text from either
                $null = [System.Threading.Tasks.Task]::WaitAny([System.Threading.Tasks.Task[]]@($Open | ForEach-Object { $_.Task }),50)
                # Iterate over the outputs that are still open
                ForEach ($Stream in $Open) {
                    # Determine if this read has finished
                    If ($Stream.Task.IsCompleted -eq $true) {
                        # Read has finished; get the number of characters
                        [Int32]$Count = $Stream.Task.GetAwaiter().GetResult()
                        # Determine if the output has ended
                        If ($Count -eq 0) {
                            # Output has ended; close it
                            $Stream.Task = $null
                            $Stream.Reader.Dispose()
                        } Else {
                            # Output has more text; keep it and read on
                            $null = $Stream.Text.Append($Stream.Buffer,0,$Count)
                            $Stream.Task = $Stream.Reader.ReadAsync($Stream.Buffer,0,$Stream.Buffer.Length)
                        }
                    }
                }
            } Else {
                # Both outputs have ended; wait for the program itself
                $null = $Process.WaitForExit(50)
            }
            # Determine if the program has just ended
            If ($Exited -eq $false -And $Process.HasExited -eq $true) {
                # Program has just ended; start the clock for the rest of its output
                $Exited = $true
                $DrainClock.Start()
            }
            # Determine if the program has ended, and its outputs have too or have had long enough
            If ($Exited -eq $true -And (@($Streams | Where-Object { $null -ne $_.Task }).Count -eq 0 -Or $DrainClock.ElapsedMilliseconds -ge $DrainMilliseconds)) {
                # Finished
                break
            }
            # Determine if the program has run out of time
            If ($Exited -eq $false -And $TimeoutSeconds -gt 0 -And $Clock.Elapsed.TotalSeconds -ge $TimeoutSeconds) {
                # Program has run out of time; stop it and everything it started, then read what is left
                $TimedOut = $true
                Stop-OZOProcessTree -Process $Process -Job $Job
                $Exited = $true
                $DrainClock.Start()
            }
        }
        # A program stopped at the time limit has no exit code of its own
        $ExitCode = $null
        # Determine if the program ended by itself
        If ($TimedOut -eq $false) {
            # Program ended by itself; get its exit code
            $ExitCode = [Int32]$Process.ExitCode
        }
        # Return the result
        return [PSCustomObject]@{
            ExitCode       = $ExitCode
            StandardOutput = $Streams[0].Text.ToString()
            StandardError  = $Streams[1].Text.ToString()
            TimedOut       = $TimedOut
        }
    } Finally {
        # Determine if the program was started
        If ($null -ne $Process) {
            # Program was started; determine if it is still running, because of Ctrl+C or an error, or if stopping it at the time limit was interrupted
            If ($Exited -eq $false -And ($TimedOut -eq $true -Or $Process.HasExited -eq $false)) {
                # Program is still running or not everything has been stopped; stop it and everything it started
                Stop-OZOProcessTree -Process $Process -Job $Job
            }
            # Release the process
            $Process.Dispose()
        }
        # Determine if there is a job object
        If ($null -ne $Job) {
            # There is a job object; release it, which leaves any program still in it running
            $Job.Handle.Dispose()
        }
    }
}

# Invoke-OZOProcess function
Function Invoke-OZOProcess {
    <#
        .SYNOPSIS
        Starts a program in this console, waits for it to finish and returns its exit code.
        .DESCRIPTION
        The Invoke-OZOProcess function starts a program with System.Diagnostics.ProcessStartInfo, without the shell, so the program shares this console and inherits this process's environment. It waits for the program to finish and returns its exit code. Unlike Start-Process -Wait, it never loses the exit code, and unlike Start-Process -PassThru in Windows PowerShell 5.1, it never returns an empty one. It throws when the program can't be started.
        .PARAMETER FilePath
        Specifies the program to start. Give its full path.
        .PARAMETER Arguments
        Specifies the program's command line, quoted as the program expects (see ConvertTo-OZOQuotedArgument). The default is none.
        .PARAMETER WorkingDirectory
        Specifies the folder to start the program in. A relative path is resolved from the current PowerShell location. The default is this process's working folder.
        .EXAMPLE
        Invoke-OZOProcess -FilePath (Join-Path -Path ([Environment]::GetFolderPath("System")) -ChildPath "gpupdate.exe") -Arguments "/force"
        This command refreshes Group Policy and returns gpupdate's exit code, such as 0.
        .EXAMPLE
        Invoke-OZOProcess -FilePath "C:\Tools\tool.exe" -Arguments ((ConvertTo-OZOQuotedArgument -Value "C:\My Files\") + " /quiet") -WorkingDirectory "C:\Tools"
        This command runs a tool from its own folder with a quoted path argument.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Int32. The function returns the program's exit code.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Invoke-OZOProcess.md
        .NOTES
        The function doesn't support WhatIf: wrap the call in the script's own ShouldProcess check where the program changes the computer. Give FilePath as a full path, built from [Environment]::GetFolderPath where possible: a bare name is looked up in folders such as the current folder, which someone else may be able to write to. The child inherits this process's PSModulePath unchanged, so Windows PowerShell started this way from PowerShell 7 sees PowerShell 7's module folders.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Int32])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the program to start. Give its full path.")][ValidateNotNullOrEmpty()][String]$FilePath,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the program's command line, quoted as the program expects.")][AllowEmptyString()][String]$Arguments = "",
        [Parameter(Mandatory=$false,HelpMessage="Specifies the folder to start the program in.")][ValidateNotNullOrEmpty()][String]$WorkingDirectory
    )
    # Start without the shell, so the child shares this console and inherits this environment; Start-Process -Wait would lose the exit code
    $StartInfo = New-Object -TypeName System.Diagnostics.ProcessStartInfo -ArgumentList $FilePath,$Arguments
    $StartInfo.UseShellExecute = $false
    # Determine if a working folder was given
    If ($PSBoundParameters.ContainsKey("WorkingDirectory") -eq $true) {
        # Working folder was given; start the program in it
        $StartInfo.WorkingDirectory = Resolve-OZOWorkingDirectory -WorkingDirectory $WorkingDirectory
    }
    # Start the program; this throws when it can't be started
    $Process = [System.Diagnostics.Process]::Start($StartInfo)
    # Try to wait for the program to finish
    Try {
        $Process.WaitForExit()
        # Success; return its exit code
        return [Int32]$Process.ExitCode
    } Finally {
        # Release the process
        $Process.Dispose()
    }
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

# Resolve-OZOAccountName function
Function Resolve-OZOAccountName {
    <#
        .SYNOPSIS
        Translates a security identifier (SID) to an account name, or returns the SID when it can't.
        .DESCRIPTION
        The Resolve-OZOAccountName function returns the account name for a SID in the form DOMAIN\name (for a local account, COMPUTER\name). When the SID isn't well formed, or Windows can't translate it (for example, a deleted account or an unreachable domain), it returns the text it was given, so a message can always name the account somehow. It never throws.
        .PARAMETER Sid
        Specifies the SID, such as S-1-5-18. An empty string is returned as it is.
        .EXAMPLE
        Resolve-OZOAccountName -Sid "S-1-5-32-544"
        This command returns BUILTIN\Administrators (in the language of Windows).
        .EXAMPLE
        "S-1-5-21-1-2-3-4999" | Resolve-OZOAccountName
        This command returns S-1-5-21-1-2-3-4999 when no such account exists.
        .INPUTS
        System.String. You can pipe SIDs to this function.
        .OUTPUTS
        System.String. The function returns the account name, or the SID.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Resolve-OZOAccountName.md
        .NOTES
        Translating a domain SID can ask a domain controller, which takes time when it is unreachable. Account names are in the language of Windows (NT AUTHORITY\SYSTEM, for example, is translated). Why a SID wasn't translated is written to the verbose stream.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the SID.",ValueFromPipeline=$true)][AllowNull()][AllowEmptyString()][String]$Sid
    )
    # Process each SID supplied through the pipeline
    Process {
        # Try to translate the SID to an account name
        Try {
            # Return the account name
            ([System.Security.Principal.SecurityIdentifier]::new($Sid)).Translate([System.Security.Principal.NTAccount]).Value
            # Success
        } Catch {
            # Failure; return the SID itself
            Write-Verbose -Message ("Unable to translate '" + $Sid + "' to an account name: " + $_.Exception.GetBaseException().Message)
            $Sid
        }
    }
}

# New-OZODownloadClient function; private
Function New-OZODownloadClient {
    <#
        .SYNOPSIS
        Creates the HttpClient that Save-OZODownload uses. Private: the tests mock it.
        .DESCRIPTION
        The client doesn't follow redirects itself, so Save-OZODownload can check that every hop is https. It has no timeout, because a large download takes a long time. Disposing the client disposes its handler.
        .PARAMETER UserAgent
        Specifies the User-Agent header. It throws an ArgumentException when the header isn't valid.
    #>

    # Parameters
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions','',Justification='Creates an object in memory; changes nothing.')]
    [CmdLetBinding()] [OutputType("System.Net.Http.HttpClient")] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the User-Agent header.")][ValidateNotNullOrEmpty()][String]$UserAgent
    )
    # Load System.Net.Http, which Windows PowerShell 5.1 doesn't load by default; this loads an assembly and compiles nothing
    Add-Type -AssemblyName System.Net.Http -ErrorAction Stop
    # Create the handler without automatic redirects, and the client; disposing the client disposes the handler
    $Handler = New-Object -TypeName System.Net.Http.HttpClientHandler
    $Handler.AllowAutoRedirect = $false
    $Client = New-Object -TypeName System.Net.Http.HttpClient -ArgumentList $Handler,$true
    $Client.Timeout = [System.Threading.Timeout]::InfiniteTimeSpan
    # Try to set the User-Agent header
    Try {
        $Client.DefaultRequestHeaders.UserAgent.ParseAdd($UserAgent)
        # Success
    } Catch {
        # Failure; release the client and stop
        $Client.Dispose()
        throw [System.ArgumentException]::new(("The user agent '" + $UserAgent + "' isn't a valid User-Agent header, such as Example/1.0."),"UserAgent")
    }
    # Return the client
    return $Client
}

# Copy-OZODownloadStream function; private
Function Copy-OZODownloadStream {
    <#
        .SYNOPSIS
        Copies a download stream to a file stream, optionally hashing it and showing a throttled progress bar. Private.
        .DESCRIPTION
        Copies InputStream to OutputStream in 1 MB blocks and returns the number of bytes copied. With a Hasher, it adds each block to the hash and finishes the hash at the end. With ShowProgress, it updates a Write-Progress bar at most twice a second, and completes it at the end; without it, it writes no progress at all.
        .PARAMETER InputStream
        Specifies the stream to read.
        .PARAMETER OutputStream
        Specifies the stream to write.
        .PARAMETER Length
        Specifies the expected length in bytes, or -1 when it isn't known.
        .PARAMETER Activity
        Specifies the progress bar's activity text.
        .PARAMETER ShowProgress
        Shows the progress bar.
        .PARAMETER Hasher
        Specifies a hash algorithm to add each block to. The function finishes the hash.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Int64])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the stream to read.")][System.IO.Stream]$InputStream,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the stream to write.")][System.IO.Stream]$OutputStream,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the expected length in bytes.")][Int64]$Length = -1,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the progress bar's activity text.")][String]$Activity = "Downloading",
        [Parameter(Mandatory=$false,HelpMessage="Shows the progress bar.")][Switch]$ShowProgress,
        [Parameter(Mandatory=$false,HelpMessage="Specifies a hash algorithm to add each block to.")][System.Security.Cryptography.HashAlgorithm]$Hasher
    )
    # Show progress in this function only when asked, whatever the caller's preference; a script may hide cmdlets' own progress bars
    $ProgressPreference = "SilentlyContinue"
    # Determine if progress is wanted
    If ($ShowProgress -eq $true) {
        # Progress is wanted; show it in this function
        $ProgressPreference = "Continue"
    }
    # Set up the buffer, the byte count and the clock that throttles the progress bar
    [Byte[]]$Buffer = New-Object -TypeName Byte[] -ArgumentList 1048576
    [Int64]$Total = 0
    $Clock = [System.Diagnostics.Stopwatch]::StartNew()
    [Int64]$Shown = -1000
    # Read and write until the input stream ends
    While (($Read = $InputStream.Read($Buffer,0,$Buffer.Length)) -gt 0) {
        $OutputStream.Write($Buffer,0,$Read)
        $Total += $Read
        # Determine if the download is being hashed
        If ($null -ne $Hasher) {
            # Download is being hashed; add the block
            $null = $Hasher.TransformBlock($Buffer,0,$Read,$null,0)
        }
        # Determine if progress is wanted and half a second has passed since the last update; updating on every block slows the download
        If ($ShowProgress -eq $true -And ($Clock.ElapsedMilliseconds - $Shown) -ge 500) {
            # Progress is due; update the progress bar
            $Shown = $Clock.ElapsedMilliseconds
            # Determine if the length is known
            If ($Length -gt 0) {
                # Length is known; show the percentage
                Write-Progress -Activity $Activity -Status ("{0:N0} of {1:N0} MB" -f [Math]::Floor($Total / 1MB),[Math]::Ceiling($Length / 1MB)) -PercentComplete ([Math]::Min(100,[Int32](($Total * 100) / $Length)))
            } Else {
                # Length is unknown; show the bytes so far
                Write-Progress -Activity $Activity -Status ("{0:N0} MB" -f [Math]::Floor($Total / 1MB))
            }
        }
    }
    # Determine if the download is being hashed
    If ($null -ne $Hasher) {
        # Download is being hashed; finish the hash
        $null = $Hasher.TransformFinalBlock((New-Object -TypeName Byte[] -ArgumentList 0),0,0)
    }
    # Determine if progress is wanted
    If ($ShowProgress -eq $true) {
        # Progress is wanted; complete the progress bar
        Write-Progress -Activity $Activity -Completed
    }
    # Return the number of bytes copied
    return [Int64]$Total
}

# Save-OZODownload function
Function Save-OZODownload {
    <#
        .SYNOPSIS
        Downloads a file over https, streaming it to disk, with an optional progress bar and SHA-256 check.
        .DESCRIPTION
        The Save-OZODownload function downloads a URI to a file. It streams the body straight to the file, so a large download doesn't fill memory, and it is much faster than Invoke-WebRequest -OutFile with its progress bar in Windows PowerShell 5.1. It follows redirects itself, at most MaximumRedirection of them, and refuses any address that isn't https, the first or a redirect, before requesting it. It throws on an HTTP error. It replaces any file at OutFile. When the download fails, the server sent a length (Content-Length) and a different number of bytes arrived, or its hash doesn't match ExpectedSha256, it deletes the file it wrote and throws. It returns nothing.
        .PARAMETER Uri
        Specifies the https address to download.
        .PARAMETER OutFile
        Specifies the file to write. A relative path is resolved from the current PowerShell location. It must be a file system path.
        .PARAMETER Activity
        Specifies the progress bar's activity text. The default is Downloading.
        .PARAMETER ShowProgress
        Indicates that the function shows a progress bar, updated at most twice a second. Without it, the function writes no progress.
        .PARAMETER MaximumRedirection
        Specifies how many redirects to follow, from 0 to 100. The default is 10. A redirect beyond the limit throws.
        .PARAMETER UserAgent
        Specifies the User-Agent header, such as MyScript/1.2.0; some servers, such as the GitHub API, refuse a request without one. The default is OZO-PowerShell-Module/ followed by this module's version, which names no person or computer.
        .PARAMETER ExpectedSha256
        Specifies the SHA-256 hash that the downloaded file must have, as 64 hexadecimal characters in either case. The hash is computed while the file downloads.
        .PARAMETER AllowCustomCertificateValidation
        Indicates that, in Windows PowerShell 5.1, the function downloads even when the session has replaced certificate checking with [System.Net.ServicePointManager]::ServerCertificateValidationCallback; the function then warns. Without this switch, it throws a System.InvalidOperationException before it connects to anything: a callback such as { $true } accepts any certificate, so an attacker on the network could serve a different file. Use it only when you know what the callback checks. PowerShell 7 ignores the callback, so the switch has no effect there.
        .EXAMPLE
        Save-OZODownload -Uri "https://example.com/files/tool.zip" -OutFile "C:\Temp\tool.zip" -ShowProgress
        This command downloads tool.zip to C:\Temp, showing its progress.
        .EXAMPLE
        Save-OZODownload -Uri $Uri -OutFile $Partial -UserAgent "ExampleScript/1.0.0" -ExpectedSha256 $Sha256 -ErrorAction Stop
        This command downloads a file, checks its SHA-256 hash, and throws, leaving no file, when the hash doesn't match.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        None. The function returns nothing.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Save-OZODownload.md
        .NOTES
        The function doesn't support WhatIf: wrap the call in the script's own ShouldProcess check. There is no timeout, because a large file takes a long time. The error messages contain the addresses, so don't put secrets, such as tokens, in a URI. The file is written where OutFile leads, following any link in its path: choose a folder that only trusted accounts can change. Don't download straight into a folder that a less trusted account can change, such as a user's Downloads folder (see Get-OZOUserDownloadsPath): download to a folder that only administrators can change, then move the file. Download to a temporary name and rename it once complete, so that an interrupted download is never mistaken for a whole one.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Void])] Param (
        [Parameter(Mandatory=$true,Position=0,HelpMessage="Specifies the https address to download.")][ValidateNotNullOrEmpty()][String]$Uri,
        [Parameter(Mandatory=$true,Position=1,HelpMessage="Specifies the file to write.")][ValidateNotNullOrEmpty()][String]$OutFile,
        [Parameter(Mandatory=$false,Position=2,HelpMessage="Specifies the progress bar's activity text.")][String]$Activity = "Downloading",
        [Parameter(Mandatory=$false,HelpMessage="Indicates that the function shows a progress bar.")][Switch]$ShowProgress,
        [Parameter(Mandatory=$false,HelpMessage="Specifies how many redirects to follow, from 0 to 100.")][ValidateRange(0,100)][Int32]$MaximumRedirection = 10,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the User-Agent header.")][ValidateNotNullOrEmpty()][String]$UserAgent,
        [Parameter(Mandatory=$false,HelpMessage="Specifies the SHA-256 hash that the downloaded file must have.")][ValidatePattern('\A[0-9A-Fa-f]{64}\z')][String]$ExpectedSha256,
        [Parameter(Mandatory=$false,HelpMessage="Indicates that, in Windows PowerShell 5.1, the function downloads even when the session has replaced certificate checking with [System.Net.ServicePointManager]::ServerCertificateValidationCallback. Use it only when you know what the callback checks.")][Switch]$AllowCustomCertificateValidation
    )
    # Determine if this is Windows PowerShell (.NET Framework), whose HttpClient obeys the session's certificate callback, and the session has set one; PowerShell 7's HttpClient ignores it
    If ($PSVersionTable.PSEdition -ne "Core" -And $null -ne [System.Net.ServicePointManager]::ServerCertificateValidationCallback) {
        # Callback is set; determine if the caller hasn't allowed it
        If ($AllowCustomCertificateValidation -eq $false) {
            # Caller hasn't allowed it; refuse before connecting, because the callback may accept any certificate
            throw [System.InvalidOperationException]::new("Save-OZODownload won't download while [System.Net.ServicePointManager]::ServerCertificateValidationCallback replaces certificate checking in this session; it may accept any certificate. Remove the callback, or add -AllowCustomCertificateValidation if you trust what it checks.")
        }
        # Caller has allowed it; warn that https is only as trustworthy as the callback
        Write-Warning -Message "The session's ServerCertificateValidationCallback replaces certificate checking, so the download trusts whatever it accepts; the connection may not be protected against interception."
    }
    # Get the output file's full path; .NET would resolve a relative path from the process's folder, not the PowerShell location
    $Provider = $null
    $Drive = $null
    [String]$OutPath = $PSCmdlet.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile,[ref]$Provider,[ref]$Drive)
    # Determine if the path isn't in the file system
    If ($Provider.Name -ne "FileSystem") {
        # Path isn't in the file system; stop
        throw [System.ArgumentException]::new(("The output file '" + $OutFile + "' isn't a file system path."),"OutFile")
    }
    # Determine if no User-Agent was given
    If ($PSBoundParameters.ContainsKey("UserAgent") -eq $false) {
        # No User-Agent was given; use the module's name and version, which name no person or computer
        $UserAgent = "OZO-PowerShell-Module/" + [String]$ExecutionContext.SessionState.Module.Version
    }
    # Load System.Net.Http, whose types this function names, because Windows PowerShell 5.1 doesn't load it by default
    Add-Type -AssemblyName System.Net.Http -ErrorAction Stop
    # Create the client, which doesn't follow redirects itself, so each hop can be checked for https
    $Client = New-OZODownloadClient -UserAgent $UserAgent
    $Response = $null
    $InputStream = $null
    $OutputStream = $null
    $Hasher = $null
    [Boolean]$Created = $false
    [Boolean]$Completed = $false
    # Try to download; the finally block releases everything, and deletes the file unless the download completed
    Try {
        # Get the first address
        [Uri]$Next = $null
        # Determine if the address isn't absolute
        If ([System.Uri]::TryCreate($Uri,[System.UriKind]::Absolute,[ref]$Next) -eq $false) {
            # Address isn't absolute; refuse it
            throw ("Refusing to download from '" + $Uri + "', because it isn't an https address.")
        }
        # Iterate over the hops until one isn't a redirect
        For ([Int32]$Hop = 0; $true; $Hop++) {
            # Determine if this hop isn't https
            If ($Next.IsAbsoluteUri -eq $false -Or $Next.Scheme -ne "https") {
                # Hop isn't https; refuse it before requesting it
                throw ("Refusing to download from '" + $Next.OriginalString + "', because it isn't an https address.")
            }
            # Read the headers first, so the body streams instead of loading into memory
            $Response = $Client.GetAsync($Next,[System.Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult()
            [Int32]$Status = [Int32]$Response.StatusCode
            # Determine if the response isn't a redirect with a location; then it is the download
            If (@(301,302,303,307,308) -notcontains $Status -Or $null -eq $Response.Headers.Location) {
                # Response isn't a redirect; stop following
                Break
            }
            # Determine if the limit of redirects is reached
            If ($Hop -ge $MaximumRedirection) {
                # Limit is reached; stop
                throw ("Too many redirects downloading '" + $Uri + "'; the limit is " + $MaximumRedirection + ".")
            }
            # Get the location that the redirect gives
            [Uri]$Location = $Response.Headers.Location
            # Determine if the location is relative
            If ($Location.IsAbsoluteUri -eq $false) {
                # Location is relative; resolve it against this hop
                $Location = New-Object -TypeName System.Uri -ArgumentList $Next,$Location
            }
            # Release the redirect response and follow the location
            $Next = $Location
            $Response.Dispose()
            $Response = $null
        }
        # Throw if the server returned an HTTP error
        $null = $Response.EnsureSuccessStatusCode()
        # Set the length, or -1 when the server didn't send one
        [Int64]$Length = -1
        # Determine if the server sent a length
        If ($null -ne $Response.Content.Headers.ContentLength) {
            # Length is known; keep it
            $Length = [Int64]$Response.Content.Headers.ContentLength
        }
        # Open the download, and the file, replacing any file already there
        $InputStream = $Response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
        $OutputStream = New-Object -TypeName System.IO.FileStream -ArgumentList $OutPath,([System.IO.FileMode]::Create),([System.IO.FileAccess]::Write),([System.IO.FileShare]::None)
        $Created = $true
        # Determine if a hash is expected
        If ($PSBoundParameters.ContainsKey("ExpectedSha256") -eq $true) {
            # Hash is expected; compute it while copying, so the file isn't read twice
            $Hasher = [System.Security.Cryptography.SHA256]::Create()
        }
        # Copy the download to the file
        [Int64]$Received = Copy-OZODownloadStream -InputStream $InputStream -OutputStream $OutputStream -Length $Length -Activity $Activity -ShowProgress:$ShowProgress -Hasher $Hasher
        # Determine if the server sent a length and a different number of bytes arrived; a connection cut short may end the stream without an error
        If ($Length -ge 0 -And $Received -ne $Length) {
            # Download is incomplete; stop, and the finally block deletes the file
            throw ("The download from '" + $Uri + "' ended after " + $Received + " of " + $Length + " bytes.")
        }
        # Determine if a hash is expected
        If ($null -ne $Hasher) {
            # Hash is expected; get the actual hash
            [String]$Actual = ([System.BitConverter]::ToString($Hasher.Hash) -replace '-','')
            # Determine if the hash doesn't match; -ne ignores case
            If ($Actual -ne $ExpectedSha256) {
                # Hash doesn't match; stop, and the finally block deletes the file
                throw ("The SHA-256 hash of the download from '" + $Uri + "' is " + $Actual + ", not " + $ExpectedSha256.ToUpperInvariant() + ".")
            }
        }
        # Success
        $Completed = $true
    } Finally {
        # Iterate over the hasher, the file, the stream, the response and the client; release each
        ForEach ($Disposable in @($Hasher,$OutputStream,$InputStream,$Response,$Client)) {
            # Determine if there is something to release
            If ($null -ne $Disposable) {
                # There is something to release; release it
                $Disposable.Dispose()
            }
        }
        # Determine if this call created the file and the download didn't complete
        If ($Created -eq $true -And $Completed -eq $false) {
            # Try to delete the incomplete file
            Try {
                [System.IO.File]::Delete($OutPath)
                # Success
            } Catch {
                # Failure; say so, and the original error still stops the download
                Write-Warning -Message ("Unable to delete the incomplete download '" + $OutPath + "': " + $_.Exception.GetBaseException().Message)
            }
        }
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

# Get-OZODistinguishedNameValue function; private
Function Get-OZODistinguishedNameValue {
    <#
        .SYNOPSIS
        Returns the values of one attribute in a DER-encoded distinguished name. Private.
        .DESCRIPTION
        Reads the encoded name itself (a SEQUENCE of SETs of SEQUENCEs of an object identifier and a value), so a value can't pass for another attribute, as a quoted value can in the name's text. It returns each value whose object identifier is Oid, in order, and nothing when there is none. It throws when the encoding is malformed, or a matching value has a string type it doesn't know, so a caller that catches the error fails closed. Windows PowerShell 5.1 has no ASN.1 reader, so this one reads only what a name needs.
        .PARAMETER RawData
        Specifies the encoded name, such as an X500DistinguishedName's RawData.
        .PARAMETER Oid
        Specifies the attribute's object identifier in dotted form, such as 2.5.4.3 for the common name (CN) or 2.5.4.10 for the organization (O).
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([String])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the encoded name.")][AllowEmptyCollection()][Byte[]]$RawData,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the attribute's object identifier in dotted form.")][ValidatePattern('\A[0-9]+(\.[0-9]+)+\z')][String]$Oid
    )
    # Set up the reader of one element's header; it returns the tag and where the content starts and ends, and throws when the element runs past Limit
    $ReadElement = {
        Param ([Int32]$Offset,[Int32]$Limit,[Byte]$Tag)
        # Determine if there is no room for a tag and a length, or the tag isn't the one expected
        If ($Offset + 2 -gt $Limit -Or $RawData[$Offset] -ne $Tag) {
            # Element is missing or of the wrong type; stop
            throw ("The name's encoding is malformed: expected tag " + $Tag + " at byte " + $Offset + ".")
        }
        [Int32]$Position = $Offset + 2
        [Int64]$Length = $RawData[$Offset + 1]
        # Determine if the length is in the long form, in the bytes that follow
        If ($Length -ge 0x80) {
            [Int32]$Count = $Length -band 0x7F
            # Determine if the long form is indefinite, too long or runs past the element
            If ($Count -eq 0 -Or $Count -gt 4 -Or $Position + $Count -gt $Limit) {
                # Length can't be read; stop
                throw ("The name's encoding is malformed: a bad length at byte " + $Offset + ".")
            }
            $Length = 0
            # Iterate over the length's bytes, most significant first
            For ([Int32]$Index = 0; $Index -lt $Count; $Index++) {
                $Length = ($Length * 256) + $RawData[$Position + $Index]
            }
            $Position += $Count
        }
        # Determine if the content runs past the element that holds it
        If ($Position + $Length -gt $Limit) {
            # Content is cut short; stop
            throw ("The name's encoding is malformed: the element at byte " + $Offset + " is cut short.")
        }
        [PSCustomObject]@{ Start = $Position; End = [Int32]($Position + $Length) }
    }
    # Read the outer SEQUENCE (tag 0x30), which must be the whole of the data
    $Name = & $ReadElement 0 $RawData.Length 0x30
    # Determine if anything follows the name
    If ($Name.End -ne $RawData.Length) {
        # Data follows the name; stop
        throw "The name's encoding is malformed: data follows the name."
    }
    # Iterate over the relative distinguished names, each a SET (tag 0x31)
    For ([Int32]$SetOffset = $Name.Start; $SetOffset -lt $Name.End; $SetOffset = $Set.End) {
        $Set = & $ReadElement $SetOffset $Name.End 0x31
        # Iterate over the attributes in the SET, each a SEQUENCE (tag 0x30) of an object identifier and a value
        For ([Int32]$PairOffset = $Set.Start; $PairOffset -lt $Set.End; $PairOffset = $Pair.End) {
            $Pair = & $ReadElement $PairOffset $Set.End 0x30
            $Identifier = & $ReadElement $Pair.Start $Pair.End 0x06
            # Decode the object identifier: base-128 numbers, the first holding the first two arcs
            $Arcs = [System.Collections.Generic.List[Int64]]::new()
            [Int64]$Arc = 0
            [Boolean]$Pending = $false
            # Iterate over the identifier's bytes
            For ([Int32]$Index = $Identifier.Start; $Index -lt $Identifier.End; $Index++) {
                $Arc = ($Arc * 128) + ($RawData[$Index] -band 0x7F)
                $Pending = (($RawData[$Index] -band 0x80) -ne 0)
                # Determine if this byte ends a number
                If ($Pending -eq $false) {
                    # Number is complete; keep it
                    $Arcs.Add($Arc)
                    $Arc = 0
                }
            }
            # Determine if the identifier is empty or ends inside a number; a number too large for Int64 has already thrown
            If ($Arcs.Count -eq 0 -Or $Pending -eq $true) {
                # Identifier can't be read; stop
                throw "The name's encoding is malformed: an object identifier can't be read."
            }
            # Split the first number into the first two arcs, and join them all with dots
            [Int64]$First = [Math]::Min(2,[Math]::Floor($Arcs[0] / 40))
            [String]$Dotted = (@($First,($Arcs[0] - ($First * 40))) + @($Arcs | Select-Object -Skip 1)) -join "."
            # Read the value, which is the rest of the SEQUENCE: one element of any tag
            [Byte]$ValueTag = 0
            # Determine if there is a value
            If ($Identifier.End -lt $Pair.End) {
                # Value is present; take its tag
                $ValueTag = $RawData[$Identifier.End]
            }
            $Value = & $ReadElement $Identifier.End $Pair.End $ValueTag
            # Determine if the value doesn't end the SEQUENCE
            If ($Value.End -ne $Pair.End) {
                # Something else follows the value; stop
                throw "The name's encoding is malformed: an attribute has more than one value."
            }
            # Determine if this is the attribute wanted
            If ($Dotted -eq $Oid) {
                # Attribute is wanted; choose the decoder for its string type
                $Encoding = Switch ($ValueTag) {
                    0x0C { New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false,$true }
                    0x13 { [System.Text.Encoding]::ASCII }
                    0x16 { [System.Text.Encoding]::ASCII }
                    0x14 { [System.Text.Encoding]::GetEncoding(28591) }
                    0x1E { New-Object -TypeName System.Text.UnicodeEncoding -ArgumentList $true,$false,$true }
                    0x1C { New-Object -TypeName System.Text.UTF32Encoding -ArgumentList $true,$false,$true }
                    Default { $null }
                }
                # Determine if the string type is unknown
                If ($null -eq $Encoding) {
                    # String type is unknown; stop rather than guess
                    throw ("The name's attribute " + $Oid + " has a string type (tag " + $ValueTag + ") that can't be read.")
                }
                # Return the value
                $Encoding.GetString($RawData,$Value.Start,($Value.End - $Value.Start))
            }
        }
    }
}

# Test-OZOMicrosoftSignature function
Function Test-OZOMicrosoftSignature {
    <#
        .SYNOPSIS
        Tests whether a file has a valid Authenticode signature from Microsoft Corporation.
        .DESCRIPTION
        The Test-OZOMicrosoftSignature function returns an object with Valid and Reason. Valid is True only when the file's Authenticode signature is Valid (the signature and its certificate chain are trusted on this computer), the signing certificate's subject has a common name (CN) in CommonName and the organization (O) Microsoft Corporation, and the certificate was issued by a certificate authority whose organization is Microsoft Corporation. Otherwise Valid is False and Reason says why, in words that fit after "because": for example, "its Authenticode signature is NotSigned." Reason is empty when Valid is True.
        .PARAMETER Path
        Specifies the file. Wildcards aren't expanded.
        .PARAMETER CommonName
        Specifies the signer common names (CN) to accept, compared whole and without regard to case. The default is Microsoft Corporation, which signs most Microsoft downloads, such as the Windows ADK and PowerShell 7. Windows' own files are signed by Microsoft Windows (and usually through a catalog), and the Windows SDK's signtool.exe by Microsoft Windows Kits Publisher.
        .EXAMPLE
        Test-OZOMicrosoftSignature -Path "C:\Program Files\PowerShell\7\pwsh.exe"
        This command returns Valid True and an empty Reason.
        .EXAMPLE
        $Check = Test-OZOMicrosoftSignature -Path $Installer; If ($Check.Valid -eq $false) { throw ("Refusing to run the installer, because " + $Check.Reason) }
        This command refuses an installer that isn't signed by Microsoft Corporation.
        .EXAMPLE
        Test-OZOMicrosoftSignature -Path $SignTool -CommonName "Microsoft Corporation","Microsoft Windows Kits Publisher"
        This command also accepts the signer of the Windows SDK's tools.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Management.Automation.PSCustomObject. The function returns an object with Valid (Boolean) and Reason (String).
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Test-OZOMicrosoftSignature.md
        .NOTES
        Windows only; on another operating system the function throws. A file that doesn't exist or whose signature can't be read returns Valid False; it doesn't throw. The names are read from the certificate's encoded subject and issuer, not from their text, where a quoted value could look like another attribute; the subject must have exactly one CN and one O, and the issuer exactly one O. The check is only as good as the trust in this computer's root certificates: a root certificate added by someone else could make a forged signature Valid. The check is made once; check the file again, or copy it somewhere only administrators can change first, if someone else could replace it before it runs.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([PSCustomObject])] Param (
        [Parameter(Mandatory=$true,Position=0,HelpMessage="Specifies the file.")][ValidateNotNullOrEmpty()][String]$Path,
        [Parameter(Mandatory=$false,Position=1,HelpMessage="Specifies the signer common names (CN) to accept.")][ValidateNotNullOrEmpty()][String[]]$CommonName = @("Microsoft Corporation")
    )
    # Determine if the operating system isn't Windows
    If ((Test-OZOWindowsPlatform) -eq $false) {
        # Operating system isn't Windows; stop
        $PSCmdlet.ThrowTerminatingError((Get-OZOPlatformError -CommandName $MyInvocation.MyCommand.Name))
    }
    # Try to get the signature
    Try {
        $Signature = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop
        # Success
    } Catch {
        # Failure; return the reason
        return [PSCustomObject]@{ Valid = $false; Reason = ("its Authenticode signature can't be read (" + $_.Exception.GetBaseException().Message + ").") }
    }
    # Get the status; Valid only when the signature and its chain are trusted
    [String]$Status = Get-OZOPropertyValue -InputObject $Signature -Name "Status"
    # Determine if the signature isn't valid
    If ($Status -ne "Valid") {
        # Signature isn't valid; return the reason
        return [PSCustomObject]@{ Valid = $false; Reason = ("its Authenticode signature is " + $Status + ".") }
    }
    # Get the signer's subject and issuer as text, for the reason
    $Signer = Get-OZOPropertyValue -InputObject $Signature -Name "SignerCertificate"
    [String]$Subject = Get-OZOPropertyValue -InputObject $Signer -Name "Subject"
    [String]$Issuer = Get-OZOPropertyValue -InputObject $Signer -Name "Issuer"
    # Get the names from the certificate's encoded subject and issuer, not from the text, where a quoted value can look like another attribute; CN is 2.5.4.3 and O is 2.5.4.10
    [String[]]$SubjectCN = @()
    [String[]]$SubjectO = @()
    [String[]]$IssuerO = @()
    # Determine if there is a signer certificate
    If ($Signer -is [System.Security.Cryptography.X509Certificates.X509Certificate2]) {
        # Signer certificate exists; try to read its names
        Try {
            $SubjectCN = @(Get-OZODistinguishedNameValue -RawData $Signer.SubjectName.RawData -Oid "2.5.4.3")
            $SubjectO = @(Get-OZODistinguishedNameValue -RawData $Signer.SubjectName.RawData -Oid "2.5.4.10")
            $IssuerO = @(Get-OZODistinguishedNameValue -RawData $Signer.IssuerName.RawData -Oid "2.5.4.10")
            # Success
        } Catch {
            # Failure; a name that can't be read is refused below
            Write-Verbose -Message ("Unable to read the signer's names: " + $_.Exception.Message)
            $SubjectCN = @()
        }
    }
    # Get whether the subject has exactly one common name, and it is one of those accepted; -contains ignores case
    [Boolean]$NameAccepted = ($SubjectCN.Count -eq 1 -And $CommonName -contains $SubjectCN[0])
    # Determine if the common name isn't accepted, or the signer or issuer doesn't have exactly one organization, Microsoft Corporation
    If ($NameAccepted -eq $false -Or $SubjectO.Count -ne 1 -Or $SubjectO[0] -ne "Microsoft Corporation" -Or $IssuerO.Count -ne 1 -Or $IssuerO[0] -ne "Microsoft Corporation") {
        # Signer isn't accepted; return the reason
        return [PSCustomObject]@{ Valid = $false; Reason = ("it is signed by '" + $Subject + "', issued by '" + $Issuer + "', not Microsoft Corporation.") }
    }
    # Signature is acceptable; return
    return [PSCustomObject]@{ Valid = $true; Reason = "" }
}

# Test-OZOModuleSignature function
Function Test-OZOModuleSignature {
    <#
        .SYNOPSIS
        Tests the Authenticode signature of every code file in a module folder against the certificates you trust.
        .DESCRIPTION
        The Test-OZOModuleSignature function returns one object (Result, Path and Detail) for each code file, each link and each missing required file in the folder and its subfolders, hidden items included. A code file (.ps1, .psm1, .psd1, .ps1xml, .cdxml, .cat, .dll or .exe) passes only when its Authenticode signature is Valid, carries a timestamp, and was made by a certificate whose thumbprint is in Thumbprint. A link or junction fails, the folder itself included, and so does a required file that is missing. Other files, such as help and settings XML, aren't code that PowerShell loads, so they aren't checked. Result is Pass or Fail.
        .PARAMETER Path
        Specifies the module's version folder, such as C:\Program Files\WindowsPowerShell\Modules\OZO\1.10.0.
        .PARAMETER Thumbprint
        Specifies the SHA1 thumbprints of the signing certificates to accept. The comparison ignores case.
        .PARAMETER RequiredFile
        Specifies the names of the files that must be in the folder, such as OZO.psd1. The default is none.
        .EXAMPLE
        Test-OZOModuleSignature -Path $Folder -Thumbprint $Thumbprints -RequiredFile "OZO.psd1","OZO.psm1" | Where-Object { $_.Result -eq "Fail" }
        This command returns only the failures; nothing means every code file passed and the required files are there.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Management.Automation.PSCustomObject. The function returns objects with Result (Pass or Fail), Path and Detail.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Test-OZOModuleSignature.md
        .NOTES
        Windows only; on another operating system the function throws. It throws when the folder can't be listed. A folder with no code files returns nothing unless RequiredFile names some, so check for the files you expect. It doesn't check the folders above Path for links. Use the result before anything loads the module, and keep the folder where only administrators can change it, because a file checked here can be replaced afterwards.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([PSCustomObject])] Param (
        [Parameter(Mandatory=$true,Position=0,HelpMessage="Specifies the module's version folder.")][ValidateNotNullOrEmpty()][String]$Path,
        [Parameter(Mandatory=$true,Position=1,HelpMessage="Specifies the SHA1 thumbprints of the signing certificates to accept.")][ValidateNotNullOrEmpty()][String[]]$Thumbprint,
        [Parameter(Mandatory=$false,Position=2,HelpMessage="Specifies the names of the files that must be in the folder.")][AllowEmptyCollection()][String[]]$RequiredFile = @()
    )
    # Determine if the operating system isn't Windows
    If ((Test-OZOWindowsPlatform) -eq $false) {
        # Operating system isn't Windows; stop
        $PSCmdlet.ThrowTerminatingError((Get-OZOPlatformError -CommandName $MyInvocation.MyCommand.Name))
    }
    # Set the extensions of code files, which must be signed
    [String[]]$CodeExtensions = @(".ps1",".psm1",".psd1",".ps1xml",".cdxml",".cat",".dll",".exe")
    # Get the folder itself, without following it if it is a link
    $Folder = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    # Determine if the folder itself is a link or junction
    If (($Folder.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
        # Folder is a link or junction; it fails
        [PSCustomObject]@{ Result = "Fail"; Path = $Folder.FullName; Detail = "Link or junction" }
    }
    # Get everything in the folder, hidden items included
    $Items = @(Get-ChildItem -LiteralPath $Path -Recurse -Force -ErrorAction Stop)
    # Iterate over the items
    ForEach ($Item in $Items) {
        # Determine if the item is a link or junction
        If (($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            # Item is a link or junction; it fails
            [PSCustomObject]@{ Result = "Fail"; Path = $Item.FullName; Detail = "Link or junction" }
            Continue
        }
        # Determine if the item is a folder or not a code file
        If ($Item.PSIsContainer -eq $true -Or $CodeExtensions -notcontains $Item.Extension.ToLowerInvariant()) {
            # Item is a folder or a data file; nothing to check
            Continue
        }
        # Try to get the file's signature
        Try {
            $Signature = Get-AuthenticodeSignature -LiteralPath $Item.FullName -ErrorAction Stop
            # Success
        } Catch {
            # Failure; the file fails
            [PSCustomObject]@{ Result = "Fail"; Path = $Item.FullName; Detail = ("Unable to read the signature: " + $_.Exception.GetBaseException().Message) }
            Continue
        }
        # Get the signer's thumbprint, and whether the signature is timestamped
        $Signer = Get-OZOPropertyValue -InputObject $Signature -Name "SignerCertificate"
        [String]$SignerThumbprint = "none"
        # Determine if there is a signer
        If ($null -ne $Signer) {
            # Signer exists; get its thumbprint
            $SignerThumbprint = [String](Get-OZOPropertyValue -InputObject $Signer -Name "Thumbprint")
        }
        [Boolean]$Timestamped = ($null -ne (Get-OZOPropertyValue -InputObject $Signature -Name "TimeStamperCertificate"))
        [String]$Status = Get-OZOPropertyValue -InputObject $Signature -Name "Status"
        # Determine if the file is validly signed, timestamped and by an accepted certificate; a missing signer never passes, even if a caller lists "none"
        If ($Status -eq "Valid" -And $null -ne $Signer -And $Thumbprint -contains $SignerThumbprint -And $Timestamped -eq $true) {
            # File is validly signed, timestamped and by an accepted certificate; it passes
            [PSCustomObject]@{ Result = "Pass"; Path = $Item.FullName; Detail = ("Signed by " + $SignerThumbprint) }
        } Else {
            # File fails; describe its signature
            [PSCustomObject]@{ Result = "Fail"; Path = $Item.FullName; Detail = ("Status " + $Status + "; signer " + $SignerThumbprint + "; timestamped " + $Timestamped) }
        }
    }
    # Iterate over the required files
    ForEach ($Name in $RequiredFile) {
        # Determine if the required file is missing
        If ((Test-Path -LiteralPath (Join-Path -Path $Path -ChildPath $Name) -PathType Leaf) -eq $false) {
            # File is missing; it fails
            [PSCustomObject]@{ Result = "Fail"; Path = (Join-Path -Path $Path -ChildPath $Name); Detail = "Missing" }
        }
    }
}

# Test-OZOProcessScript function
Function Test-OZOProcessScript {
    <#
        .SYNOPSIS
        Tests whether this PowerShell process was started to run a script with -File, and not with -NoExit.
        .DESCRIPTION
        The Test-OZOProcessScript function returns True when the first script named on this process's command line has the same file name as the script you give, and the command line has no -NoExit, and otherwise False. A script uses it to decide whether it may call $Host.SetShouldExit() before exit: a module loaded through #Requires can make PowerShell report exit code 0 for a -File run whatever the script passes to exit, and SetShouldExit() sets the code again, but it would also end a console that ran the script with -NoExit, or a session that dot-sourced it. The script calls SetShouldExit() and exit itself.
        .PARAMETER ScriptPath
        Specifies the full path of the script, usually $PSCommandPath. An empty path returns False.
        .PARAMETER CommandLineArgument
        Specifies this process's command-line arguments. The default is [Environment]::GetCommandLineArgs().
        .EXAMPLE
        If (Test-OZOProcessScript -ScriptPath $PSCommandPath) { $Host.SetShouldExit($ExitCode) }; exit $ExitCode
        This command sets the process's exit code when this script is the process's -File target, then exits with it.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Boolean. The function returns True if the process was started to run the script and not with -NoExit, and otherwise False.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Test-OZOProcessScript.md
        .NOTES
        It compares file names only, so a script of the same name in another folder also matches. Any argument that starts with -noe, --noe or /noe counts as -NoExit, even one meant for the script.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the full path of the script, usually `$PSCommandPath.")][AllowEmptyString()][String]$ScriptPath,
        [Parameter(Mandatory=$false,HelpMessage="Specifies this process's command-line arguments.")][AllowEmptyCollection()][AllowEmptyString()][String[]]$CommandLineArgument = [System.Environment]::GetCommandLineArgs()
    )
    # Determine if there is no script path
    If ([String]::IsNullOrEmpty($ScriptPath) -eq $true) {
        # No script path; return
        return $false
    }
    # Get the first script named on the command line, which is the script that this process was started to run, if any
    [String]$StartedScript = $CommandLineArgument | Where-Object { $_ -like "*.ps1" } | Select-Object -First 1
    # Return whether it is this script and the process wasn't started with -NoExit
    return ($StartedScript -match ('(^|[\\/])' + [Regex]::Escape((Split-Path -Path $ScriptPath -Leaf)) + '$') -And @($CommandLineArgument | Where-Object { $_ -match '^[-/]+noe' }).Count -eq 0)
}

# Test-OZOWow64Process function
Function Test-OZOWow64Process {
    <#
        .SYNOPSIS
        Tests whether this is a 32-bit process on 64-bit Windows.
        .DESCRIPTION
        The Test-OZOWow64Process function returns True when Windows is 64-bit and this PowerShell process is 32-bit (running under WOW64), and otherwise False. A script that needs 64-bit PowerShell uses it to decide whether to run again with Invoke-OZO64BitRelaunch.
        .EXAMPLE
        Test-OZOWow64Process
        This command returns True in 32-bit Windows PowerShell (under SysWOW64) on 64-bit Windows, and False in 64-bit PowerShell or on 32-bit Windows.
        .INPUTS
        None. You can't pipe objects to this function.
        .OUTPUTS
        System.Boolean. The function returns True for a 32-bit process on 64-bit Windows and otherwise False.
        .LINK
        https://github.com/onezeroone-dev/OZO-PowerShell-Module/blob/main/Documentation/Test-OZOWow64Process.md
        .NOTES
        This isn't the opposite of Get-OZO64BitPowerShell: on 32-bit Windows, both return False.
    #>

    # Parameters
    [CmdLetBinding()] [OutputType([Boolean])] Param ()
    # Return whether the operating system is 64-bit and this process isn't
    return ([System.Environment]::Is64BitOperatingSystem -eq $true -And [System.Environment]::Is64BitProcess -eq $false)
}

# Export the public functions
Export-ModuleMember -Function `
    ConvertTo-OZOQuotedArgument,
    Get-OZO64BitPowerShell,
    Get-OZO8601Date,
    Get-OZODesktopUserSid,
    Get-OZOHostname,
    Get-OZONumberIsOdd,
    Get-OZOPendingReboot,
    Get-OZOPropertyValue,
    Get-OZORelaunchArgument,
    Get-OZOSecureRandomIndex,
    Get-OZOUserDownloadsPath,
    Get-OZOUserInteractive,
    Get-OZOYesNo,
    Invoke-OZO64BitRelaunch,
    Invoke-OZOCapturedProcess,
    Invoke-OZOProcess,
    New-OZOSecurePassword,
    Resolve-OZOAccountName,
    Save-OZODownload,
    Send-OZOMail,
    Test-OZOLocalAdministrator,
    Test-OZOMicrosoftSignature,
    Test-OZOModuleSignature,
    Test-OZOProcessScript,
    Test-OZOWow64Process
