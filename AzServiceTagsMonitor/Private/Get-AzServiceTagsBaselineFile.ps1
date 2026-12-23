#requires -Version 5.1
<#
.SYNOPSIS
    Reads one baseline file (local or remote) into a local temp file.

.DESCRIPTION
    Abstracts baseline input:
      - Local path: copies the file to the destination temp file.
      - https URL:   downloads the blob (managed identity) to the
        destination temp file. A 404 means the blob does not exist yet
        and is treated as a first run, not an error.

    Returns the temp file path, or $null when the baseline file does not
    exist yet (first run).
#>
function Get-AzServiceTagsBaselineFile {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$BaselinePath,

        [Parameter(Mandatory = $true)]
        [string]$FileName,

        [Parameter(Mandatory = $true)]
        [string]$DestinationFile
    )

    if (Test-AzServiceTagsBaselineIsRemote -Path $BaselinePath) {
        $token = Get-AzServiceTagsAccessToken
        $uri = "$($BaselinePath.TrimEnd('/'))/$FileName"

        try {
            Invoke-WebRequest `
                -Uri $uri `
                -OutFile $DestinationFile `
                -Headers @{
                    'Authorization' = "Bearer $token"
                    'x-ms-version'  = '2019-12-12'
                } `
                -UseBasicParsing
        }
        catch {
            $response = $_.Exception.Response

            # 404 = blob does not yet exist = first run, not an error.
            if ($response -and [int]$response.StatusCode -eq 404) {
                return $null
            }

            throw
        }

        return $DestinationFile
    }

    $source = Join-Path -Path $BaselinePath -ChildPath $FileName

    if (-not (Test-Path -Path $source)) {
        return $null
    }

    Copy-Item `
        -Path $source `
        -Destination $DestinationFile `
        -Force

    return $DestinationFile
}
