#Requires -Version 5.1
<#
.SYNOPSIS
    Main entry script for the Azure Service Tags Change Monitor.

.DESCRIPTION
    Imports the AzServiceTagsMonitor module and runs the change detection.
    Output is an HTML report file only (ServiceTags_Changes.html) when
    changes are detected. No email is sent.

    Baseline storage:
      - Default: local folder (same as the script folder).
      - Optional: an Azure Storage blob container URL, passed via
        -BaselinePath. Access is authenticated with the managed identity
        of the host (Azure Automation runbook or Azure VM), so no SAS
        token or storage key is needed. This is the right setup for Azure
        Automation runbooks, where the sandbox disk is not persistent.

    Required RBAC for the remote baseline:
      The managed identity needs the 'Storage Blob Data Contributor'
      role on the baseline container.

    Optional report publishing:
      Pass -ReportContainerUrl (for example the $web static website
      container) to upload the HTML report as a static page. The
      managed identity also needs Storage Blob Data Contributor on
      that container.

.EXAMPLE
    .\Run-ServiceTagsMonitor.ps1

.EXAMPLE
    .\Run-ServiceTagsMonitor.ps1 -WorkingFolder 'C:\scratch' -BaselinePath 'C:\ServiceTags'

.EXAMPLE
    .\Run-ServiceTagsMonitor.ps1 `
        -BaselinePath 'https://mystorageaccount.blob.core.windows.net/servicetags'
#>
param(
    [Parameter(Mandatory = $false)]
    [string]$WorkingFolder,

    [Parameter(Mandatory = $false)]
    [string]$BaselinePath,

    [Parameter(Mandatory = $false)]
    [string]$ReportContainerUrl,

    [Parameter(Mandatory = $false)]
    [string]$ReportBlobName = 'ServiceTags_Changes.html'
)

$ErrorActionPreference = 'Stop'

# ------------------------------------------------------------
# Import the module (relative to this script)
# ------------------------------------------------------------
$ModulePath = Join-Path -Path $PSScriptRoot -ChildPath 'AzServiceTagsMonitor'

if (-not (Test-Path -Path (Join-Path $ModulePath 'AzServiceTagsMonitor.psd1'))) {
    throw "Module not found at: $ModulePath"
}

Import-Module -Name $ModulePath -Force

# ------------------------------------------------------------
# Default the working folder to the script folder
# ------------------------------------------------------------
if ([string]::IsNullOrWhiteSpace($WorkingFolder)) {
    $WorkingFolder = $PSScriptRoot
}

# ------------------------------------------------------------
# Run the monitor (HTML report output only, no email)
# ------------------------------------------------------------
try {
    $ReportPath = Invoke-AzServiceTagsChangeMonitor `
        -WorkingFolder $WorkingFolder `
        -BaselinePath $BaselinePath `
        -ReportContainerUrl $ReportContainerUrl `
        -ReportBlobName $ReportBlobName

    if ($ReportPath) {
        Write-Host ''
        Write-Host "Change report available at: $ReportPath"
    }
    else {
        Write-Host ''
        Write-Host 'No HTML report was generated (no changes detected, or first-run baseline created).'
    }
}
catch {
    Write-Error $_.Exception.Message
    exit 1
}
