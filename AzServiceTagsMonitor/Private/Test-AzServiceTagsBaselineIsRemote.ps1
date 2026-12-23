#requires -Version 5.1
<#
.SYNOPSIS
    Tests whether the baseline location is a remote (https) location.

.DESCRIPTION
    Returns $true when the baseline path is an https URL (for example an
    Azure Storage blob container endpoint) instead of a local folder path.
#>
function Test-AzServiceTagsBaselineIsRemote {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Path
    )

    return ($Path -match '^https?://')
}
