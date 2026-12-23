#requires -Version 5.1
<#
.SYNOPSIS
    Generates the HTML for a single summary card table cell.

.DESCRIPTION
    Renders a table-based summary card with an inline-styled label and a
    colored numeric value. Table layout and inline styles are used because
    many email clients strip <style> blocks and do not support CSS
    grid/flexbox.
#>
function New-SummaryCardHtml {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Label,

        [Parameter(Mandatory = $true)]
        [int]$Value,

        [Parameter(Mandatory = $true)]
        [string]$Color
    )

    $safeLabel = ConvertTo-HtmlEncodedText -Value $Label

    return @"
<td valign="top" width="20%" style="padding:6px;">
  <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="background-color:#ffffff;border:1px solid #e1dfdd;border-collapse:separate;border-radius:8px;">
    <tr>
      <td style="padding:14px;font-family:Segoe UI,Arial,sans-serif;color:#323130;">
        <div style="font-size:12px;line-height:18px;color:#605e5c;">$safeLabel</div>
        <div style="font-size:28px;line-height:34px;font-weight:bold;color:$Color;margin-top:6px;">$Value</div>
      </td>
    </tr>
  </table>
</td>
"@
}
