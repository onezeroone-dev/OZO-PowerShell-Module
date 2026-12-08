<#
    .SYNOPSIS
    Runs the OZO module's unit tests.
    .DESCRIPTION
    Imports Pester 5.5 or later explicitly, because Windows PowerShell 5.1 ships with Pester 3.4, then runs every test in the Tests\Unit folder against the module in this repository (never an installed copy). The unit tests mock everything external: no mail is sent, nothing prompts, and nothing on the computer is changed. Some tests start child PowerShell sessions of the same edition to check Get-OZOUserInteractive. Run the script in both PowerShell 7 and Windows PowerShell 5.1.

    Tests tagged KnownIssue describe the correct behaviour for a review finding that the code doesn't meet yet; each also carries the finding's ID as a tag (for example M1). They are excluded by default and listed in a warning. Use -IncludeKnownIssues to run them as well; until the findings are fixed, exactly those tests are expected to fail.

    The script exits with 0 only when the whole run passed. Otherwise it exits with the number of failed tests, containers and blocks (at least 1), so a test file that fails to load also fails the run. It writes a warning naming each skipped test, with the reason given to Set-ItResult -Skipped -Because, if any; skipped tests don't change the exit code.
    .PARAMETER Output
    Specifies the Pester output verbosity: None, Normal, Detailed or Diagnostic. The default is Normal.
    .PARAMETER IncludeKnownIssues
    Also runs the tests tagged KnownIssue, which fail until their findings are fixed.
    .EXAMPLE
    pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
    Runs the unit tests in PowerShell 7.
    .EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
    Runs the unit tests in Windows PowerShell 5.1.
    .EXAMPLE
    pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1 -IncludeKnownIssues
    Runs the unit tests and the known-issue tests in PowerShell 7.
#>

# Parameters
[CmdletBinding()]
Param (
    [Parameter(Mandatory = $false)][ValidateSet("None", "Normal", "Detailed", "Diagnostic")][String]$Output = "Normal",
    [Parameter(Mandatory = $false)][Switch]$IncludeKnownIssues
)
# Import Pester 5.5 or later; Windows PowerShell 5.1 ships with Pester 3.4
Import-Module -Name Pester -MinimumVersion 5.5.0 -ErrorAction Stop
# Configure Pester to run the unit tests
$Configuration = New-PesterConfiguration
$Configuration.Run.Path = (Join-Path -Path $PSScriptRoot -ChildPath "Unit")
$Configuration.Run.PassThru = $true
$Configuration.Output.Verbosity = $Output
# Determine if the known-issue tests should be excluded
If ($IncludeKnownIssues -eq $false) {
    # Exclude them; they fail until their findings are fixed
    $Configuration.Filter.ExcludeTag = @("KnownIssue")
}
# Run the tests
$Result = Invoke-Pester -Configuration $Configuration
# Iterate over the skipped tests; warn about each one, so a skip is never silent, without changing the exit code
ForEach ($Test in @($Result.Skipped | Where-Object { $null -ne $_ })) {
    # Get the reason that Set-ItResult -Skipped -Because recorded; a test skipped with -Skip, or without -Because, records none
    $Reason = (@($Test.ErrorRecord | Where-Object { $null -ne $_ } | ForEach-Object { $_.Exception.Message -replace '^is skipped(, because |$)', '' } | Where-Object { [String]::IsNullOrWhiteSpace($_) -eq $false }) -join "; ")
    # Determine if no reason was recorded
    If ([String]::IsNullOrEmpty($Reason) -eq $true) {
        # No reason; say so
        $Reason = "no reason given"
    }
    Write-Warning -Message ("Skipped: " + $Test.ExpandedPath + " (" + $Reason + ")")
}
# Iterate over the known-issue tests that were excluded; name each with its finding ID
# Iterate over them once per test definition; a data-driven test appears once per case, with its name template unexpanded
ForEach ($Group in @($Result.NotRun | Where-Object { $null -ne $_ -and $_.Tag -contains "KnownIssue" } | Group-Object -Property { $_.Path -join "." })) {
    $Test = $Group.Group[0]
    Write-Warning -Message ("Known issue, not run: " + ($Test.Path -join ".") + " (" + $Group.Count + " case(s)) [" + ((@($Test.Tag | Where-Object { $_ -ne "KnownIssue" })) -join ", ") + "]")
}
# Report the PowerShell and Pester versions in the verbose stream
Write-Verbose -Message ("PowerShell " + $PSVersionTable.PSVersion + ", Pester " + (Get-Module -Name Pester).Version)
# Determine if the run did not pass; a container that fails to load or a failed BeforeAll leaves its tests uncounted, so FailedCount alone can be 0
If ($Result.Result -ne "Passed") {
    # Run did not pass; exit with the number of failed tests, containers and blocks, and at least 1
    exit ([Math]::Max(1, ($Result.FailedCount + $Result.FailedContainersCount + $Result.FailedBlocksCount)))
}
# Run passed; exit with 0
exit 0
