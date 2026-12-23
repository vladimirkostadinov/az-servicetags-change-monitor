#requires -Version 5.1
<#
.SYNOPSIS
    Generates the standalone, email-safe Azure Service Tags change report
    as an HTML file.

.DESCRIPTION
    Renders the complete change report using table-based layout and inline
    styles only:
      - No CSS grid/flexbox
      - No <style> blocks or CSS variables
      - Table layout so it renders correctly in Outlook and other clients
      - Readable as a standalone HTML file in a browser

.PARAMETER Version
    Service Tags publication version (yyyymmdd).

.PARAMETER ChangeNumber
    Change number from the Service Tags JSON.

.PARAMETER AddedServiceTags
    Names of newly added Service Tags.

.PARAMETER RemovedServiceTags
    Names of removed Service Tags.

.PARAMETER ModifiedServiceTags
    PSCustomObjects with ServiceTag, Added and Removed prefix arrays.

.PARAMETER OutputFile
    Full path of the HTML report to write.
#>
function New-AzServiceTagsChangeReport {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [int]$ChangeNumber,

        [Parameter(Mandatory = $false)]
        [array]$AddedServiceTags = @(),

        [Parameter(Mandatory = $false)]
        [array]$RemovedServiceTags = @(),

        [Parameter(Mandatory = $false)]
        [array]$ModifiedServiceTags = @(),

        [Parameter(Mandatory = $true)]
        [string]$OutputFile
    )

    $generatedOn  = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $safeVersion   = ConvertTo-HtmlEncodedText -Value $Version

    $addedServiceTagCount   = @($AddedServiceTags).Count
    $removedServiceTagCount = @($RemovedServiceTags).Count
    $modifiedServiceTagCount = @($ModifiedServiceTags).Count
    $addedPrefixCount   = (@($ModifiedServiceTags | ForEach-Object { @($_.Added) })).Count
    $removedPrefixCount = (@($ModifiedServiceTags | ForEach-Object { @($_.Removed) })).Count

    $html = @"
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<title>Azure Service Tags Change Report</title>
</head>
<body style="margin:0;padding:0;background-color:#f5f5f5;color:#323130;font-family:Segoe UI,Arial,sans-serif;">
  <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="background-color:#f5f5f5;border-collapse:collapse;">
    <tr>
      <td style="padding:24px;">
        <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="background-color:#0078d4;border-collapse:separate;border-radius:8px;">
          <tr>
            <td style="padding:24px;font-family:Segoe UI,Arial,sans-serif;color:#ffffff;">
              <h1 style="margin:0 0 10px 0;font-size:28px;line-height:34px;color:#ffffff;">Azure Service Tags Change Report</h1>
              <div style="font-size:14px;line-height:22px;color:#ffffff;">
                <strong>Version:</strong> $safeVersion<br />
                <strong>Change Number:</strong> $ChangeNumber<br />
                <strong>Generated:</strong> $generatedOn
              </div>
            </td>
          </tr>
        </table>

        <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="border-collapse:collapse;margin-top:12px;">
          <tr>
            $(New-SummaryCardHtml -Label 'Added Service Tags' -Value $addedServiceTagCount -Color '#107c10')
            $(New-SummaryCardHtml -Label 'Removed Service Tags' -Value $removedServiceTagCount -Color '#d13438')
            $(New-SummaryCardHtml -Label 'Modified Service Tags' -Value $modifiedServiceTagCount -Color '#0078d4')
            $(New-SummaryCardHtml -Label 'Added Prefixes' -Value $addedPrefixCount -Color '#107c10')
            $(New-SummaryCardHtml -Label 'Removed Prefixes' -Value $removedPrefixCount -Color '#d13438')
          </tr>
        </table>

        $(New-ServiceListHtml -Title 'Added Service Tags' -Items $AddedServiceTags -Color '#107c10' -Prefix '+')
        $(New-ServiceListHtml -Title 'Removed Service Tags' -Items $RemovedServiceTags -Color '#d13438' -Prefix '-')
"@

    $html += @"
        <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="background-color:#ffffff;border:1px solid #e1dfdd;border-collapse:separate;border-radius:8px;margin-top:16px;">
          <tr>
            <td style="padding:18px;font-family:Segoe UI,Arial,sans-serif;color:#323130;">
              <h2 style="margin:0 0 12px 0;font-size:20px;line-height:26px;color:#0078d4;">Modified Service Tags</h2>
"@

    if ($modifiedServiceTagCount -gt 0) {
        foreach ($change in (@($ModifiedServiceTags) | Sort-Object ServiceTag)) {
            $serviceName = ConvertTo-HtmlEncodedText -Value $change.ServiceTag

            $html += @"
              <h3 style="margin:18px 0 8px 0;font-size:16px;line-height:22px;color:#323130;">$serviceName</h3>
              <table cellpadding="0" cellspacing="0" border="0" width="100%" style="border-collapse:collapse;margin-bottom:12px;">
                <tr>
                  <th align="left" width="50%" style="border:1px solid #ddd;background-color:#edebe9;padding:9px;font-family:Segoe UI,Arial,sans-serif;font-size:13px;color:#323130;">Added Prefixes</th>
                  <th align="left" width="50%" style="border:1px solid #ddd;background-color:#edebe9;padding:9px;font-family:Segoe UI,Arial,sans-serif;font-size:13px;color:#323130;">Removed Prefixes</th>
                </tr>
                <tr>
                  <td valign="top" style="border:1px solid #ddd;padding:9px;font-family:Consolas,'Courier New',monospace;font-size:13px;color:#107c10;">
"@

            if (@($change.Added).Count -gt 0) {
                foreach ($prefix in (@($change.Added) | Sort-Object)) {
                    $safePrefix = ConvertTo-HtmlEncodedText -Value $prefix
                    $html += '                    <div style="white-space:nowrap;color:#107c10;">+ ' + $safePrefix + '</div>' + "`r`n"
                }
            }
            else {
                $html += '                    <div style="font-family:Segoe UI,Arial,sans-serif;color:#605e5c;font-style:italic;">None</div>'
            }

            $html += @"
                  </td>
                  <td valign="top" style="border:1px solid #ddd;padding:9px;font-family:Consolas,'Courier New',monospace;font-size:13px;color:#d13438;">
"@

            if (@($change.Removed).Count -gt 0) {
                foreach ($prefix in (@($change.Removed) | Sort-Object)) {
                    $safePrefix = ConvertTo-HtmlEncodedText -Value $prefix
                    $html += '                    <div style="white-space:nowrap;color:#d13438;">- ' + $safePrefix + '</div>' + "`r`n"
                }
            }
            else {
                $html += '                    <div style="font-family:Segoe UI,Arial,sans-serif;color:#605e5c;font-style:italic;">None</div>'
            }

            $html += @"
                  </td>
                </tr>
              </table>
"@
        }
    }
    else {
        $html += '              <div style="font-size:13px;line-height:20px;color:#605e5c;font-style:italic;">None</div>'
    }

    $html += @"
            </td>
          </tr>
        </table>

        <div style="font-family:Segoe UI,Arial,sans-serif;color:#605e5c;font-size:12px;line-height:18px;margin-top:20px;">
          Generated by Azure Service Tags Change Monitor.
        </div>
      </td>
    </tr>
  </table>
</body>
</html>
"@

    $html | Set-Content -Path $OutputFile -Encoding UTF8

    return $OutputFile
}
