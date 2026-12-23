#requires -Version 5.1
<#
.SYNOPSIS
    Deserializes a Service Tags JSON file on any PowerShell edition.

.DESCRIPTION
    On PowerShell 6/7 (all operating systems) this is a plain
    ConvertFrom-Json, whose Newtonsoft-based parser has no practical
    size limit.

    On Windows PowerShell 5.1 the built-in ConvertFrom-Json uses the
    .NET JavaScriptSerializer, which enforces a hard-coded
    maxJsonLength of 2,097,152 characters. The Azure Service Tags
    file is well over that limit (typically 4-5 MB), so the built-in
    cmdlet fails with:

      "Error during serialization or deserialization using the JSON
       JavaScriptSerializer. The length of the string exceeds the
       value set on the maxJsonLength property."

    On 5.1 this function therefore deserializes directly with
    JavaScriptSerializer and a raised MaxJsonLength, returning a
    Hashtable graph whose members are accessible with the same dot
    notation the rest of the module already uses.

.PARAMETER Path
    Path of the JSON file to deserialize.
#>
function ConvertFrom-AzServiceTagsJson {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $rawJson = Get-Content `
        -Path $Path `
        -Raw

    if ($PSVersionTable.PSEdition -eq 'Core') {
        return ($rawJson | ConvertFrom-Json)
    }

    Add-Type `
        -AssemblyName System.Web.Extensions

    $serializer = New-Object `
        -TypeName System.Web.Script.Serialization.JavaScriptSerializer

    $serializer.MaxJsonLength = [int]::MaxValue

    return $serializer.DeserializeObject($rawJson)
}
