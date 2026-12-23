#requires -Version 5.1
<#
.SYNOPSIS
    Obtains an Azure Storage access token via managed identity.

.DESCRIPTION
    Returns a bearer token for the Azure Storage resource
    (https://storage.azure.com/) using managed identity, in this order:

      1. The Azure Automation / App Service environment variables
         IDENTITY_ENDPOINT and IDENTITY_HEADER.
      2. The Azure Instance Metadata Service (IMDS) endpoint, used when
         the script runs on an Azure VM with a managed identity.
      3. Otherwise an informative error is thrown.

    The managed identity must be assigned the 'Storage Blob Data
    Contributor' role on the baseline container.
#>
function Get-AzServiceTagsAccessToken {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $resource = 'https://storage.azure.com/'

    # 1. Azure Automation / App Service / Functions sandbox
    if ($env:IDENTITY_ENDPOINT) {
        $uri = "$($env:IDENTITY_ENDPOINT)?resource=$([uri]::EscapeDataString($resource))&api-version=2019-08-01"

        $response = Invoke-RestMethod `
            -Method Get `
            -Uri $uri `
            -Headers @{
                'X-IDENTITY-HEADER' = $env:IDENTITY_HEADER
                'Metadata'          = $true
            }

        return $response.access_token
    }

    # 2. Azure VM (Instance Metadata Service)
    $imdsUri = "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=$([uri]::EscapeDataString($resource))"

    try {
        $response = Invoke-RestMethod `
            -Method Get `
            -Uri $imdsUri `
            -Headers @{ 'Metadata' = $true }

        return $response.access_token
    }
    catch {
        throw @'
Remote baseline locations require a managed identity.
Run this from an Azure Automation runbook or an Azure VM with a managed
identity, and make sure the identity has the Storage Blob Data
Contributor role on the baseline container. Alternatively, run with a
local -BaselinePath folder.
'@
    }
}
