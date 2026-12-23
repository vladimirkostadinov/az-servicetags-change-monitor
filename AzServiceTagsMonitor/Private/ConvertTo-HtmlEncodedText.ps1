#requires -Version 5.1
<#
.SYNOPSIS
    HTML-encodes a string value.

.DESCRIPTION
    Encodes special characters so the value can be safely embedded in HTML
    content. Null values are returned as an empty string.
#>
function ConvertTo-HtmlEncodedText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()]
        [string]$Value
    )

    if ($null -eq $Value) {
        return ''
    }

    return [System.Net.WebUtility]::HtmlEncode($Value)
}
