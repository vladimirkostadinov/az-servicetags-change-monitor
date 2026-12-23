@{

# Script module or binary module file associated with this manifest.
RootModule        = 'AzServiceTagsMonitor.psm1'

# Version number of this module.
ModuleVersion     = '1.0.0'

# Supported PSEditions
# CompatiblePSEditions = @()

# ID used to uniquely identify this module
GUID             = 'b7c4a9e2-3f5d-4c8a-9e1d-2a6f7b8c9d01'

# Author of this module
Author            = 'Vladimir Kostadinov'

# Company or vendor associated with this module
CompanyName       = 'kostadiv'

# Copyright statement for this module
Copyright         = '(c) Vladimir Kostadinov. All rights reserved.'

# Description of the functionality provided by this module
Description       = 'Monitors Azure Service Tags changes, compares against a stored baseline and generates an email-safe standalone HTML change report.'

# Minimum version of the Windows PowerShell engine required by this module
PowerShellVersion = '5.1'

# Name of the Windows PowerShell host required by this module
# PowerShellHostName = ''

# Minimum version of the Windows PowerShell host required by this module
# PowerShellHostVersion = ''

# Minimum version of Microsoft .NET Framework required by this module
# DotNetFrameworkVersion = '4.6.2'

# Processor architecture (None, X86, Amd64) required by this module
# ProcessorArchitecture = ''

# Modules that must be imported into the global environment prior to importing this module
# RequiredModules = @()

# Assemblies that must be loaded prior to importing this module
# RequiredAssemblies = @()

# Script files (.ps1) to be loaded when invoking specific functions
# ScriptsToProcess = @()

# Type files (.ps1xml) to be loaded when importing this module
# TypesToProcess = @()

# Format files (.ps1xml) to be loaded when importing this module
# FormatsToProcess = @()

# Modules to import as nested modules of the module specified in RootModule
# NestedModules = @()

# Functions to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no functions to export.
FunctionsToExport = @(
    'Invoke-AzServiceTagsChangeMonitor'
)

# Cmdlets to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no cmdlets to export.
CmdletsToExport   = @()

# Variables to export from this module
VariablesToExport = @()

# Aliases to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no aliases to export.
AliasesToExport   = @()

# DSC resources to export from this module
# DscResourcesToExport = @()

# List of all modules packaged with this module
# ModuleList = @()

# List of all files packaged with this module
FileList          = @(
    'AzServiceTagsMonitor.psm1',
    'Public\Invoke-AzServiceTagsChangeMonitor.ps1',
    'Private\Get-AzServiceTagsLatestFileUrl.ps1',
    'Private\Get-ServiceTagLookup.ps1',
    'Private\ConvertTo-HtmlEncodedText.ps1',
    'Private\ConvertTo-HtmlSafeStyleValue.ps1',
    'Private\New-SummaryCardHtml.ps1',
    'Private\New-ServiceListHtml.ps1',
    'Private\New-AzServiceTagsChangeReport.ps1',
    'Private\Test-AzServiceTagsBaselineIsRemote.ps1',
    'Private\Get-AzServiceTagsAccessToken.ps1',
    'Private\Get-AzServiceTagsBaselineFile.ps1',
    'Private\Set-AzServiceTagsBaselineFile.ps1',
    'Private\Publish-AzServiceTagsReport.ps1',
    'Private\ConvertFrom-AzServiceTagsJson.ps1'
)

# Private data to pass to the module specified in RootModule/ModuleList
PrivateData       = @{

    PSData = @{

        # Tags applied to this module. These help with module discovery when browsing online galleries.
        # Tags = @()

        # A URL to the license for this module.
        # LicenseUri = ''

        # A URL to the main website for this project.
        # ProjectUri = ''

        # A URL to an icon representing this module.
        # IconUri = ''

        # ReleaseNotes of this module
        ReleaseNotes = @'
1.0.0
- Initial module release.
- Compares the latest Azure Service Tags JSON with a stored baseline.
- Generates an email-safe, standalone HTML change report (no email sending).
'@

    } # End of PSData hashtable

} # End of PrivateData hashtable

# HelpInfo URI of this module
# HelpInfoURI = ''

# Default prefix for commands exported from this module. Override the default prefix using the Import-Module -Prefix parameter.
# DefaultCommandPrefix = ''

}
