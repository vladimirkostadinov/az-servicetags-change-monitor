#Requires -Version 5.1
<#
.SYNOPSIS
    Module root for AzServiceTagsMonitor.

.DESCRIPTION
    Dot-sources all Public and Private functions and exports the public
    commands declared in the module manifest (AzServiceTagsMonitor.psd1).
#>

# Resolve the module root folder regardless of where the module is imported from.
$ModuleRoot = $PSScriptRoot

# Import all private helper functions first.
$PrivateFunctions = Get-ChildItem `
    -Path (Join-Path $ModuleRoot 'Private') `
    -Filter '*.ps1' `
    -ErrorAction SilentlyContinue

foreach ($Function in $PrivateFunctions) {
    . $Function.FullName
}

# Import all public functions.
$PublicFunctions = Get-ChildItem `
    -Path (Join-Path $ModuleRoot 'Public') `
    -Filter '*.ps1' `
    -ErrorAction SilentlyContinue

foreach ($Function in $PublicFunctions) {
    . $Function.FullName
}

# Explicit export is handled by FunctionsToExport in the manifest.
# Re-export here to be safe when the module is dot-sourced during development.
Export-ModuleMember -Function $PublicFunctions.BaseName
