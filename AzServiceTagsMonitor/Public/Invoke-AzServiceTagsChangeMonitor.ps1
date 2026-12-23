#Requires -Version 5.1
<#
.SYNOPSIS
    Downloads the latest Azure Service Tags, compares against the stored
    baseline and generates an HTML change report when changes are detected.

.DESCRIPTION
    Workflow:
      1. Get latest Service Tags download URL
      2. Extract version from filename
      3. Download latest JSON
      4. Skip processing if version is unchanged
      5. Compare Service Tags and IP prefixes
      6. Generate a standalone, email-safe HTML report when changes are detected
      7. Update the baseline and metadata

    The baseline can live in two places:
      - A local folder (default: the working folder) for scheduled tasks
        and manual runs.
      - A remote https location, such as an Azure Storage blob container
        URL, authenticated with the managed identity of the host. This
        is the right choice for Azure Automation runbooks, where the
        sandbox disk is not persistent.

    The module never sends email. It only produces the HTML report file.

.PARAMETER WorkingFolder
    Local folder for scratch files and the generated HTML report.
    Defaults to the module root folder.

.PARAMETER ReportContainerUrl
    Optional https URL of a blob container where the HTML report is
    published as a static page, for example the $web container of a
    storage account with static website hosting enabled:
    https://mystorageaccount.blob.core.windows.net/$web
    Authenticated with the managed identity, which needs the Storage
    Blob Data Contributor role on that container. When omitted, the
    report is only written to the local WorkingFolder.

.PARAMETER ReportBlobName
    Blob name for the published report. Default: ServiceTags_Changes.html
    Use a timestamped name (for example ServiceTags_Changes_20261207.html)
    to keep a browsable history of every publication.

.PARAMETER BaselinePath
    Where the baseline files (ServiceTags_Current.json and
    ServiceTags_Metadata.json) are stored. Accepts:
      - A local folder path (default: same as WorkingFolder)
      - An https URL of a blob container, for example
        https://mystorageaccount.blob.core.windows.net/servicetags
        Access is authenticated with the managed identity of the host
        (Azure Automation runbook or Azure VM), which must have the
        Storage Blob Data Contributor role on the container.

.EXAMPLE
    Invoke-AzServiceTagsChangeMonitor

    Local baseline in the module folder.

.EXAMPLE
    Invoke-AzServiceTagsChangeMonitor -WorkingFolder 'D:\scratch' -BaselinePath 'C:\ServiceTags'

    Local baseline in a separate folder.

.EXAMPLE
    Invoke-AzServiceTagsChangeMonitor `
        -BaselinePath 'https://mystorageaccount.blob.core.windows.net/servicetags'

    Remote baseline in Azure Storage, authenticated with the managed
    identity. Suitable for an Azure Automation runbook.

.EXAMPLE
    Invoke-AzServiceTagsChangeMonitor `
        -BaselinePath 'https://mystorageaccount.blob.core.windows.net/servicetags' `
        -ReportContainerUrl 'https://mystorageaccount.blob.core.windows.net/$web' `
        -ReportBlobName 'servicetags/changes.html'

    Additionally publishes the HTML report to the $web static website
    container, served as a page when static website hosting is enabled.

.OUTPUTS
    [System.String] Full path to the HTML report when changes were detected,
    otherwise $null.
#>
function Invoke-AzServiceTagsChangeMonitor {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $false)]
        [string]$WorkingFolder,

        [Parameter(Mandatory = $false)]
        [string]$BaselinePath,

        [Parameter(Mandatory = $false)]
        [string]$ReportContainerUrl,

        [Parameter(Mandatory = $false)]
        [string]$ReportBlobName = 'ServiceTags_Changes.html'
    )

    $ProgressPreference = 'SilentlyContinue'
    $ErrorActionPreference = 'Stop'

    if ([string]::IsNullOrWhiteSpace($WorkingFolder)) {
        $WorkingFolder = $PSScriptRoot
    }

    if ([string]::IsNullOrWhiteSpace($BaselinePath)) {
        $BaselinePath = $WorkingFolder
    }

    $HtmlReport = Join-Path $WorkingFolder 'ServiceTags_Changes.html'

    # Microsoft Azure Service Tags public download page
    $DownloadPage = 'https://www.microsoft.com/en-us/download/details.aspx?id=56519'

    if (-not (Test-Path -Path $WorkingFolder)) {
        New-Item -ItemType Directory -Path $WorkingFolder -Force | Out-Null
    }

    $LatestJsonUrl = Get-AzServiceTagsLatestFileUrl -PageUrl $DownloadPage

    Write-Host 'Download URL:'
    Write-Host $LatestJsonUrl

    if ($LatestJsonUrl -notmatch 'ServiceTags_Public_(\d{8})\.json') {
        throw 'Unable to extract Service Tags version from URL.'
    }

    $CurrentVersion = $Matches[1]

    # Cross-platform temp folder: on Windows this resolves $env:TEMP, on
    # Linux/macOS it resolves TMPDIR, TMP or /tmp. ($env:TEMP does not
    # exist on non-Windows platforms and would bind $null to -Path.)
    $TempFolder = [System.IO.Path]::GetTempPath()
    $TempFile   = Join-Path $TempFolder 'ServiceTags_Latest.json'

    Invoke-WebRequest `
        -Uri $LatestJsonUrl `
        -OutFile $TempFile `
        -UseBasicParsing

    $NewJson = ConvertFrom-AzServiceTagsJson -Path $TempFile

    $CurrentChangeNumber = [int]$NewJson.changeNumber

    Write-Host ''
    Write-Host "Current Version      : $CurrentVersion"
    Write-Host "Current ChangeNumber : $CurrentChangeNumber"
    Write-Host "Baseline Location    : $BaselinePath"

    # ------------------------------------------------------------
    # Read baseline (local folder or remote blob container)
    # ------------------------------------------------------------
    $StoredVersion      = $null
    $StoredChangeNumber = $null
    $BaselineExists     = $false

    $MetadataTemp = Join-Path $WorkingFolder 'ServiceTags_Metadata.baseline.json'

    $ReadMetadataFile = Get-AzServiceTagsBaselineFile `
        -BaselinePath $BaselinePath `
        -FileName 'ServiceTags_Metadata.json' `
        -DestinationFile $MetadataTemp

    if ($ReadMetadataFile) {
        $Metadata = Get-Content `
            -Path $MetadataTemp `
            -Raw |
            ConvertFrom-Json

        $StoredVersion      = $Metadata.Version
        $StoredChangeNumber = [int]$Metadata.ChangeNumber
    }

    if ($StoredVersion -eq $CurrentVersion) {
        Write-Host ''
        Write-Host 'No new Service Tags publication found.'
        Write-Host "Stored Version: $StoredVersion"
        return $null
    }

    Write-Host ''
    Write-Host 'New publication detected.'

    $BaselineJsonTemp = Join-Path $WorkingFolder 'ServiceTags_Current.baseline.json'

    $ReadBaselineFile = Get-AzServiceTagsBaselineFile `
        -BaselinePath $BaselinePath `
        -FileName 'ServiceTags_Current.json' `
        -DestinationFile $BaselineJsonTemp

    $BaselineExists = [bool]$ReadBaselineFile

    if (-not $BaselineExists) {
        Set-AzServiceTagsBaselineFile `
            -BaselinePath $BaselinePath `
            -FileName 'ServiceTags_Current.json' `
            -SourceFile $TempFile

        $InitialMetadata = @{
            Version      = $CurrentVersion
            ChangeNumber = $CurrentChangeNumber
            LastChecked  = (Get-Date).ToString('s')
        } | ConvertTo-Json

        $InitialMetadataFile = Join-Path $WorkingFolder 'ServiceTags_Metadata.initial.json'
        $InitialMetadata | Set-Content -Path $InitialMetadataFile -Encoding UTF8

        Set-AzServiceTagsBaselineFile `
            -BaselinePath $BaselinePath `
            -FileName 'ServiceTags_Metadata.json' `
            -SourceFile $InitialMetadataFile

        Write-Host ''
        Write-Host 'Initial baseline created.'
        Write-Host 'No comparison or HTML report generated on first run.'
        return $null
    }

    $OldJson = ConvertFrom-AzServiceTagsJson -Path $BaselineJsonTemp

    if ($StoredChangeNumber -eq $CurrentChangeNumber) {
        Write-Host ''
        Write-Host 'Version changed but ChangeNumber is identical.'
        Write-Host 'Skipping comparison.'
        return $null
    }

    Write-Host ''
    Write-Host 'Comparing Service Tags...'

    $OldLookup = Get-ServiceTagLookup -Json $OldJson
    $NewLookup = Get-ServiceTagLookup -Json $NewJson

    $OldServices = @($OldLookup.Keys)
    $NewServices = @($NewLookup.Keys)

    $AddedServices = @(
        $NewServices |
            Where-Object { $_ -notin $OldServices }
    )

    $RemovedServices = @(
        $OldServices |
            Where-Object { $_ -notin $NewServices }
    )

    $ModifiedServices = @()

    if ($AddedServices.Count -gt 0) {
        Write-Host ''
        Write-Host 'Added Service Tags:'

        $AddedServices |
            Sort-Object |
            ForEach-Object {
                Write-Host " + $_"
            }
    }

    if ($RemovedServices.Count -gt 0) {
        Write-Host ''
        Write-Host 'Removed Service Tags:'

        $RemovedServices |
            Sort-Object |
            ForEach-Object {
                Write-Host " - $_"
            }
    }

    foreach ($Service in ($NewServices | Sort-Object)) {
        if (-not $OldLookup.ContainsKey($Service)) {
            continue
        }

        $OldPrefixes   = @($OldLookup[$Service])
        $NewPrefixes   = @($NewLookup[$Service])
        $AddedPrefixes = @(
            $NewPrefixes |
                Where-Object { $_ -notin $OldPrefixes }
        )
        $RemovedPrefixes = @(
            $OldPrefixes |
                Where-Object { $_ -notin $NewPrefixes }
        )

        if ($AddedPrefixes.Count -eq 0 -and $RemovedPrefixes.Count -eq 0) {
            continue
        }

        $ModifiedServices += [PSCustomObject]@{
            ServiceTag = $Service
            Added      = @($AddedPrefixes)
            Removed    = @($RemovedPrefixes)
        }

        Write-Host ''
        Write-Host '================================================'
        Write-Host "Service Tag: $Service"
        Write-Host '================================================'

        if ($AddedPrefixes.Count -gt 0) {
            Write-Host ''
            Write-Host 'Added Prefixes:'

            $AddedPrefixes |
                Sort-Object |
                ForEach-Object {
                    Write-Host " + $_"
                }
        }

        if ($RemovedPrefixes.Count -gt 0) {
            Write-Host ''
            Write-Host 'Removed Prefixes:'

            $RemovedPrefixes |
                Sort-Object |
                ForEach-Object {
                    Write-Host " - $_"
                }
        }
    }

    $ChangesDetected = (
        $AddedServices.Count -gt 0 -or
        $RemovedServices.Count -gt 0 -or
        $ModifiedServices.Count -gt 0
    )

    $ReportPath = $null

    if ($ChangesDetected) {
        $ReportPath = New-AzServiceTagsChangeReport `
            -Version $CurrentVersion `
            -ChangeNumber $CurrentChangeNumber `
            -AddedServiceTags $AddedServices `
            -RemovedServiceTags $RemovedServices `
            -ModifiedServiceTags $ModifiedServices `
            -OutputFile $HtmlReport

        Write-Host ''
        Write-Host 'HTML report created:'
        Write-Host $ReportPath

        if (-not [string]::IsNullOrWhiteSpace($ReportContainerUrl)) {
            $ReportUri = Publish-AzServiceTagsReport `
                -ContainerUrl $ReportContainerUrl `
                -BlobName $ReportBlobName `
                -SourceFile $ReportPath

            Write-Host ''
            Write-Host 'HTML report published to blob:'
            Write-Host $ReportUri

            if ($ReportContainerUrl -match '^https?://([^.]+)\.blob\.') {
                Write-Host 'Static website endpoint (if static hosting is enabled):'
                Write-Host "https://$($Matches[1]).z6.web.core.windows.net/$ReportBlobName"
                Write-Host '(verify the region suffix in the portal: z6, z7, ...)'
            }
        }
    }
    else {
        Write-Host ''
        Write-Host 'No Service Tag or IP prefix changes detected.'
    }

    # ------------------------------------------------------------
    # Write the new baseline (local folder or remote blob container)
    # ------------------------------------------------------------
    Set-AzServiceTagsBaselineFile `
        -BaselinePath $BaselinePath `
        -FileName 'ServiceTags_Current.json' `
        -SourceFile $TempFile

    $MetadataContent = @{
        Version      = $CurrentVersion
        ChangeNumber = $CurrentChangeNumber
        LastChecked  = (Get-Date).ToString('s')
    } | ConvertTo-Json

    $MetadataTempFile = Join-Path $WorkingFolder 'ServiceTags_Metadata.new.json'
    $MetadataContent | Set-Content -Path $MetadataTempFile -Encoding UTF8

    Set-AzServiceTagsBaselineFile `
        -BaselinePath $BaselinePath `
        -FileName 'ServiceTags_Metadata.json' `
        -SourceFile $MetadataTempFile

    Write-Host ''
    Write-Host 'Baseline updated successfully.'

    return $ReportPath
}
