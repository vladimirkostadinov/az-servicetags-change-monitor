#requires -Version 5.1
<#
.SYNOPSIS
    Publishes the HTML change report to a blob container as a static page.

.DESCRIPTION
    Uploads the generated HTML report to an Azure Storage blob container
    (for example the $web container used for static websites) using the
    Azure Storage REST API, authenticated with the managed identity bearer
    token. The blob is written with Content-Type 'text/html' so browsers
    render it as a page instead of downloading it.

    The managed identity must have the Storage Blob Data Contributor role
    on the target container.

.PARAMETER ContainerUrl
    https URL of the target blob container, for example
    https://mystorageaccount.blob.core.windows.net/$web

.PARAMETER BlobName
    Name of the report blob, for example ServiceTags_Changes.html or a
    timestamped name to keep a history of publications.

.PARAMETER SourceFile
    Local path of the HTML report to upload.

.EXAMPLE
    Publish-AzServiceTagsReport `
        -ContainerUrl 'https://mystorageaccount.blob.core.windows.net/$web' `
        -BlobName 'ServiceTags_Changes.html' `
        -SourceFile 'C:\ServiceTags\ServiceTags_Changes.html'
#>
function Publish-AzServiceTagsReport {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ContainerUrl,

        [Parameter(Mandatory = $true)]
        [string]$BlobName,

        [Parameter(Mandatory = $true)]
        [string]$SourceFile
    )

    $token = Get-AzServiceTagsAccessToken
    $uri = "$($ContainerUrl.TrimEnd('/'))/$BlobName"

    Invoke-RestMethod `
        -Uri $uri `
        -Method Put `
        -InFile $SourceFile `
        -ContentType 'text/html' `
        -Headers @{
            'Authorization'  = "Bearer $token"
            'x-ms-version'   = '2019-12-12'
            'x-ms-blob-type' = 'BlockBlob'
        } | Out-Null

    return $uri
}
