#requires -Version 5.1
<#
.SYNOPSIS
    Generates the HTML for a section listing Service Tags (added/removed).

.DESCRIPTION
    Renders a table-based card with a title and a one-column list of
    Service Tag names. Uses inline styles only, so the output renders
    correctly in email clients as well as in a browser.
#>
function New-ServiceListHtml {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title,

        [Parameter(Mandatory = $false)]
        [array]$Items = @(),

        [Parameter(Mandatory = $true)]
        [string]$Color,

        [Parameter(Mandatory = $true)]
        [string]$Prefix
    )

    $safeTitle = ConvertTo-HtmlEncodedText -Value $Title
    $html = @"
<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="background-color:#ffffff;border:1px solid #e1dfdd;border-collapse:separate;border-radius:8px;margin-top:16px;">
  <tr>
    <td style="padding:18px;font-family:Segoe UI,Arial,sans-serif;color:#323130;">
      <h2 style="margin:0 0 12px 0;font-size:20px;line-height:26px;color:#0078d4;">$safeTitle</h2>
"@

    if (@($Items).Count -gt 0) {
        $html += @"
      <table cellpadding="0" cellspacing="0" border="0" width="100%" style="border-collapse:collapse;">
        <tr>
          <th align="left" style="border:1px solid #ddd;background-color:#edebe9;padding:9px;font-family:Segoe UI,Arial,sans-serif;font-size:13px;color:#323130;">Service Tag</th>
        </tr>
"@

        foreach ($service in (@($Items) | Sort-Object)) {
            $safeService = ConvertTo-HtmlEncodedText -Value $service
            $html += @"
        <tr>
          <td style="border:1px solid #ddd;padding:9px;font-family:Consolas,'Courier New',monospace;font-size:13px;color:$Color;white-space:nowrap;">$Prefix $safeService</td>
        </tr>
"@
        }

        $html += @"
      </table>
"@
    }
    else {
        $html += '<div style="font-size:13px;line-height:20px;color:#605e5c;font-style:italic;">None</div>'
    }

    $html += @"
    </td>
  </tr>
</table>
"@

    return $html
}
