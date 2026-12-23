#requires -Version 5.1
<#
.SYNOPSIS
    Makes a style/attribute value safe for embedding in a quoted HTML attribute.

.DESCRIPTION
    Escapes double quotes in a value so it can be placed inside a
    double-quoted HTML attribute such as style="...". Null values are
    returned as an empty string.
#>
function ConvertTo-HtmlSafeStyleValue {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()]
        [string]$Value
    )

    if ($null -eq $Value) {
        return ''
    }

    return ($Value -replace '"', '&quot;')
}
