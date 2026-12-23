# az-servicetags-change-monitor

![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207.x-5391FE?logo=powershell)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-lightgrey)
![Azure](https://img.shields.io/badge/Azure-Service%20Tags-0078D4?logo=microsoftazure)

PowerShell module that monitors [Azure Service Tags](https://learn.microsoft.com/en-us/azure/virtual-network/service-tags-overview) publications, detects added, removed and modified IP prefixes against a stored baseline, and generates a standalone, email-safe HTML change report.

Runs as a scheduled task, on any OS with PowerShell, or as an Azure Automation runbook with managed identity.

## Why

Azure Service Tags are Microsoft-managed IP groups used in NSG, Azure Firewall and route rules instead of hardcoded addresses. The catch: Microsoft updates them regularly, and:

- **Inside Azure**, NSGs and Azure Firewall consume tag updates natively. Your rules silently change behavior with every publication.
- **Outside Azure**, nothing consumes the tags for you. Third-party firewalls, routers, VPN gateways and SIEM pipelines need the JSON parsed, translated and applied, and Microsoft pushes it to no one.
- **Enterprise security teams** generally avoid allowlisting entire tag ranges (sometimes hundreds of prefixes) when they only consume a fraction of the services inside them, but reviewing the full JSON every week does not scale.

This module closes that gap: it diffs every publication against a baseline and reports **exactly which prefixes entered or left each tag**, so the review becomes a delta instead of the whole file.

## Features

- 🔄 Detects added / removed service tags and per-tag added / removed IP prefixes (IPv4 and IPv6)
- 📄 Standalone HTML report: table layout, inline styles, renders in any browser and email client
- 🗂️ Baseline stored locally (default) or in an Azure Storage blob container for runbook scenarios
- 🔐 Managed identity authentication for Azure hosts, no SAS tokens, no stored credentials
- 🌐 Optional publish of the report to a blob container, e.g. the `$web` static website container
- ✅ Cross-platform: Windows PowerShell 5.1, PowerShell 7.x on Windows and Linux/macOS
- 🤫 Quiet when nothing changed, ideal for scheduled execution

## How it works

1. Scrape the [Microsoft download page](https://www.microsoft.com/en-us/download/details.aspx?id=56519) for the latest `ServiceTags_Public_*.json` URL
2. Extract the version (publication date) and download the JSON
3. Exit early when the version / change number is unchanged
4. Read the baseline (local folder or blob container)
5. Diff service tags and prefixes; render an HTML report when changes are found
6. Write the new baseline for the next run

First run creates the baseline without a comparison; every run after that produces a real diff.

## Repository layout

```
az-servicetags-change-monitor/
├── README.md
├── Run-ServiceTagsMonitor.ps1          # main consuming script
└── AzServiceTagsMonitor/               # PowerShell module (MS folder structure)
    ├── AzServiceTagsMonitor.psd1       # module manifest
    ├── AzServiceTagsMonitor.psm1       # dot-sources Public/ + Private/
    ├── Public/
    │   └── Invoke-AzServiceTagsChangeMonitor.ps1   # exported command
    └── Private/
        ├── Get-AzServiceTagsLatestFileUrl.ps1
        ├── Get-AzServiceTagsAccessToken.ps1
        ├── Get-AzServiceTagsBaselineFile.ps1
        ├── Set-AzServiceTagsBaselineFile.ps1
        ├── Test-AzServiceTagsBaselineIsRemote.ps1
        ├── Publish-AzServiceTagsReport.ps1
        ├── ConvertFrom-AzServiceTagsJson.ps1
        ├── Get-ServiceTagLookup.ps1
        ├── New-AzServiceTagsChangeReport.ps1
        ├── New-ServiceListHtml.ps1
        ├── New-SummaryCardHtml.ps1
        ├── ConvertTo-HtmlEncodedText.ps1
        └── ConvertTo-HtmlSafeStyleValue.ps1
```

## Usage

### Local baseline (scheduled task / manual run)

```powershell
.\Run-ServiceTagsMonitor.ps1

# or directly
Import-Module .\AzServiceTagsMonitor
$report = Invoke-AzServiceTagsChangeMonitor -WorkingFolder 'C:\ServiceTags'
```

The working folder holds the baseline files and the generated report:

| File | Purpose |
|---|---|
| `ServiceTags_Current.json` | baseline from the last processed publication |
| `ServiceTags_Metadata.json` | stored version and change number |
| `ServiceTags_Changes.html` | change report, regenerated when changes are detected |

### Azure Automation runbook (blob-backed baseline)

A runbook sandbox has no persistent disk, so point `-BaselinePath` at a durable blob container. Authentication uses the Automation Account's managed identity.

One-time setup:

```bash
# 1. Enable managed identity on the Automation Account
az automation account identity assign \
  --resource-group 'rg-automation' \
  --name 'aa-servicetags'

# 2. Grant access to the baseline container (scope it to the container)
az role assignment create \
  --assignee '<managed-identity-client-id>' \
  --role 'Storage Blob Data Contributor' \
  --scope '/subscriptions/<sub-id>/resourceGroups/rg-automation/providers/Microsoft.Storage/storageAccounts/<account>/blobServices/default/containers/servicetags'
```

Runbook body:

```powershell
Import-Module AzServiceTagsMonitor   # import the module as a module asset first

$report = Invoke-AzServiceTagsChangeMonitor `
    -WorkingFolder       $env:TEMP `
    -BaselinePath        'https://<account>.blob.core.windows.net/servicetags' `
    -ReportContainerUrl  'https://<account>.blob.core.windows.net/$web' `
    -ReportBlobName      'servicetags/changes.html'

if ($report) {
    Write-Output "Changes detected, report published."
}
```

With static website hosting enabled on the storage account, the report is served as a page from the `$web` container, a zero-infrastructure change dashboard. Use a fixed blob name for a single "latest report" page, or a timestamped name (`changes_20261207.html`) to keep a browsable history.

### Scheduled task (Windows)

```powershell
$Action  = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\ServiceTags\Run-ServiceTagsMonitor.ps1'
$Trigger = New-ScheduledTaskTrigger -Daily -At 08:00
Register-ScheduledTask -TaskName 'AzServiceTagsMonitor' -Action $Action -Trigger $Trigger
```

## Compatibility

| | Windows PowerShell 5.1 | PowerShell 7.x (Windows) | PowerShell 7.x (Linux/macOS) |
|---|---|---|---|
| Download + scrape | ✅ | ✅ | ✅ |
| JSON parsing (4-5 MB file) | ✅ ¹ | ✅ | ✅ |
| Diff + HTML report | ✅ | ✅ | ✅ |
| Local baseline | ✅ | ✅ | ✅ |
| Remote baseline / publish | ✅ ² | ✅ ² | ✅ ² |

¹ 5.1's `ConvertFrom-Json` has a 2 MB `JavaScriptSerializer` limit; the module raises it via `ConvertFrom-AzServiceTagsJson`.
² Requires managed identity, i.e. an Azure Automation runbook or an Azure VM. Local machines use the local baseline.

## Notes and limitations

- The download-page scraper picks the first `ServiceTags_Public*.json` link; if Microsoft changes the page structure, `Get-AzServiceTagsLatestFileUrl` is the single function to update.
- The report details added/removed prefixes per tag; it does not perform subnet math (merging or aggregation of adjacent ranges).
- Run artifacts (`ServiceTags_Current.json`, `ServiceTags_Metadata.json`, `ServiceTags_Changes.html`) should not be committed; see `.gitignore`.
- The module never sends email. The report is intentionally email-safe HTML so notification can be bolted on without rework.

## Contributing

Issues and PRs are welcome. Keep the MS module conventions: approved verbs, `AzServiceTags*` prefixed nouns, one function per file in `Public/` or `Private/`.

## License

[MIT](LICENSE)
