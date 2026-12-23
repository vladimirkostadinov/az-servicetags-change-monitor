#requires -Version 5.1
<#
.SYNOPSIS
    Writes one baseline file (local or remote).

.DESCRIPTION
    Abstracts baseline output:
      - Local path: copies the source file into the baseline folder,
        creating the folder when it does not exist yet.
      - https URL:   uploads the source file as a blob using the Azure
        Storage REST API, authenticated with the managed identity
        bearer token. This keeps the module free of any dependency on
        the Az PowerShell module.
#>
function Set-AzServiceTagsBaselineFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$BaselinePath,

        [Parameter(Mandatory = $true)]
        [string]$FileName,

        [Parameter(Mandatory = $true)]
        [string]$SourceFile
    )

    if (Test-AzServiceTagsBaselineIsRemote -Path $BaselinePath) {
        $token = Get-AzServiceTagsAccessToken
        $uri = "$($BaselinePath.TrimEnd('/'))/$FileName"

        Invoke-RestMethod `
            -Uri $uri `
            -Method Put `
            -InFile $SourceFile `
            -ContentType 'application/json' `
            -Headers @{
                'Authorization'  = "Bearer $token"
                'x-ms-version'   = '2019-12-12'
                'x-ms-blob-type' = 'BlockBlob'
            } | Out-Null

        return
    }

    if (-not (Test-Path -Path $BaselinePath)) {
        New-Item `
            -ItemType Directory `
            -Path $BaselinePath `
            -Force | Out-Null
    }

    Copy-Item `
        -Path $SourceFile `
        -Destination (Join-Path -Path $BaselinePath -ChildPath $FileName) `
        -Force
}
