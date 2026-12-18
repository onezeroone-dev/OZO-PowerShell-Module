<#
    .SYNOPSIS
    Helpers for unit tests that start real child processes.
    .DESCRIPTION
    Dot-source this file in a BeforeAll block. It defines:

    - Invoke-OZOTestChild, which starts a program with an exact command line (built by the test, not by PowerShell's native argument passing, which drops embedded quotes in Windows PowerShell 5.1), closes its standard input so it can never wait for input, and returns its exit code and output.
    - Write-OZOArgvEchoScript, which writes a script that saves the command-line arguments it received, as the runtime split them, to a file, one Base64 (UTF-8) line each, so that empty strings, quotes and spaces survive the trip.
    - Read-OZOArgvEcho, which reads those arguments back.
#>

# Invoke-OZOTestChild function
Function Invoke-OZOTestChild {
    <#
        .SYNOPSIS
        Starts a program with an exact command line, waits for it, and returns ExitCode, Output and Error.
    #>
    Param (
        [Parameter(Mandatory = $true)][String]$FilePath,
        [Parameter(Mandatory = $true)][AllowEmptyString()][String]$Arguments,
        [Parameter(Mandatory = $false)][Switch]$RemovePSModulePath
    )
    $StartInfo = New-Object -TypeName System.Diagnostics.ProcessStartInfo -ArgumentList $FilePath, $Arguments
    $StartInfo.UseShellExecute = $false
    $StartInfo.RedirectStandardInput = $true
    $StartInfo.RedirectStandardOutput = $true
    $StartInfo.RedirectStandardError = $true
    # Determine if the child should compute its own module path; Windows PowerShell started from PowerShell 7 would otherwise load PowerShell 7's modules
    If ($RemovePSModulePath -eq $true) {
        $null = $StartInfo.EnvironmentVariables.Remove("PSModulePath")
    }
    $Process = [System.Diagnostics.Process]::Start($StartInfo)
    Try {
        $Process.StandardInput.Close()
        # Read standard error on another thread, so a full pipe can't deadlock the child
        $ErrorTask = $Process.StandardError.ReadToEndAsync()
        $Output = $Process.StandardOutput.ReadToEnd()
        $Process.WaitForExit()
        return [PSCustomObject]@{ ExitCode = $Process.ExitCode; Output = $Output; Error = $ErrorTask.Result }
    } Finally {
        $Process.Dispose()
    }
}

# Write-OZOArgvEchoScript function
Function Write-OZOArgvEchoScript {
    <#
        .SYNOPSIS
        Writes a script that saves its command-line arguments to OutputPath, after the marker argument, and returns the script's path.
    #>
    Param (
        [Parameter(Mandatory = $true)][String]$Folder,
        [Parameter(Mandatory = $true)][String]$OutputPath
    )
    $ScriptPath = Join-Path -Path $Folder -ChildPath "argv-echo.ps1"
    # The script reads the arguments as the runtime split them, so PowerShell's own parameter binding can't change them
    $Lines = @(
        '$All = @([Environment]::GetCommandLineArgs())',
        '$Index = [Array]::IndexOf($All, "OZO-ARGV-MARKER")',
        '$Encoded = @($All | Select-Object -Skip ($Index + 1) | ForEach-Object { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes([String]$_)) })',
        ('[IO.File]::WriteAllLines(''' + $OutputPath + ''', [String[]]$Encoded)'),
        'exit 0'
    )
    Set-Content -LiteralPath $ScriptPath -Value $Lines -Encoding ASCII
    return $ScriptPath
}

# Read-OZOArgvEcho function
Function Read-OZOArgvEcho {
    <#
        .SYNOPSIS
        Reads the arguments that the echo script saved.
    #>
    Param ([Parameter(Mandatory = $true)][String]$OutputPath)
    return , [String[]]@([IO.File]::ReadAllLines($OutputPath) | ForEach-Object { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($_)) })
}
