#requires -Version 5.1
<#
.SYNOPSIS
    Retrieves the download URL of the latest Azure Service Tags JSON file.

.DESCRIPTION
    Scrapes the Microsoft download page and returns the first link matching
    the ServiceTags_Public_*.json file. Relative links are resolved to
    absolute URIs.

.PARAMETER PageUrl
    URL of the Microsoft Azure Service Tags download page.

.EXAMPLE
    Get-AzServiceTagsLatestFileUrl -PageUrl 'https://www.microsoft.com/en-us/download/details.aspx?id=56519'
#>
function Get-AzServiceTagsLatestFileUrl {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$PageUrl
    )

    Write-Host 'Retrieving latest Service Tags download URL...'

    $page = Invoke-WebRequest `
        -Uri $PageUrl `
        -UseBasicParsing

    $url = $page.Links |
        Where-Object {
            $_.href -match 'ServiceTags_Public.*\.json'
        } |
        Select-Object -First 1 -ExpandProperty href

    if (-not $url) {
        throw 'Unable to locate Service Tags JSON download URL.'
    }

    if ($url -notmatch '^https?://') {
        $baseUri = [System.Uri]$PageUrl
        $url = [System.Uri]::new($baseUri, $url).AbsoluteUri
    }

    return $url
}
