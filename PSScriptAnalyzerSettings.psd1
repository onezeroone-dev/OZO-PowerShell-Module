# PSScriptAnalyzer settings for the OZO PowerShell Module repository.
# Run from the repository root:
#   Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1
# Information-level findings (such as trailing whitespace) are checked separately with -Severity Information.
# Suppressions belong in the code, as narrowly as possible and with a justification, not in this file.
@{
    # Report errors and warnings
    Severity = @('Error', 'Warning')
}
