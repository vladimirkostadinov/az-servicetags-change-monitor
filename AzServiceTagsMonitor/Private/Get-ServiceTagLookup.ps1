#requires -Version 5.1
<#
.SYNOPSIS
    Builds a lookup hashtable of Service Tag name to address prefixes.

.DESCRIPTION
    Converts the Service Tags JSON object into a hashtable where each key is
    a Service Tag name and each value is the array of its address prefixes.

.PARAMETER Json
    Parsed Service Tags JSON object.

.EXAMPLE
    $lookup = Get-ServiceTagLookup -Json (Get-Content .\ServiceTags.json -Raw | ConvertFrom-Json)
#>
function Get-ServiceTagLookup {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory = $true)]
        [object]$Json
    )

    $lookup = @{}

    foreach ($item in $Json.values) {
        $lookup[$item.name] = @($item.properties.addressPrefixes)
    }

    return $lookup
}
