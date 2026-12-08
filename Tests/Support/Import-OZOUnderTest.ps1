<#
    .SYNOPSIS
    Imports the OZO module from this repository for the unit tests.
    .DESCRIPTION
    Dot-source this file in a BeforeAll block. It removes every loaded copy of the OZO module first, because an installed copy (for example 1.7.0 under Program Files) would make Mock -ModuleName OZO ambiguous and could put the wrong code under test, then imports the repository copy by path. It sets $script:OZOModulePath to the manifest path and $script:OZOModule to the imported module.
#>

# Remove every loaded copy of the OZO module, whichever path it came from
Get-Module -Name OZO -All | Remove-Module -Force
# Get the path of the repository's module manifest
$script:OZOModulePath = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..\OZO\OZO.psd1")).ProviderPath
# Import the repository copy of the module
$script:OZOModule = Import-Module -Name $script:OZOModulePath -Force -PassThru -ErrorAction Stop
