#!/usr/bin/pwsh
# batch-scan.ps1 - Scan multiple GitHub repos using RepoGuard AI CLI
# Runs npx tsx src/cli.ts <repo-url> sequentially and saves live timestamped logs to reports/

param(
    [int]$MaxRepos = -1,           # Maximum number of repos to scan (default: all)
    [int]$DelaySeconds = 720,      # Delay between scans in seconds (default 720 = 12 minutes)
    [switch]$TestMode              # If set, only scan 2 repos with 10-second delay
)

# 15 public GitHub repos to scan
$repos = @(
    "expressjs/express",
    "sindresorhus/is",
    "lodash/lodash",
    "axios/axios",
    "chalk/chalk",
    "tj/commander.js",
    "debug-js/debug",
    "motdotla/dotenv",
    "uuidjs/uuid",
    "colinhacks/zod",
    "validatorjs/validator.js",
    "date-fns/date-fns",
    "sindresorhus/got",
    "jprichardson/node-fs-extra",
    "pinojs/pino"
)

# If test mode, override to 2 repos with 10-second delay
if ($TestMode) {
    $MaxRepos = 2
    $DelaySeconds = 10
}

# Handle default MaxRepos (-1 = all repos)
if ($MaxRepos -le 0 -or $MaxRepos -gt $repos.Length) {
    $MaxRepos = $repos.Length
}
$reposToScan = @($repos)[0..($MaxRepos - 1)]

# Create reports directory if missing
$repoRoot = "A:\Projects\my-night-shift"
$reportsPath = Join-Path $repoRoot "reports"
if (-not (Test-Path $reportsPath)) {
    New-Item -ItemType Directory -Path $reportsPath -Force | Out-Null
    Write-Host "Created reports directory: $reportsPath"
}

# Function to run RepoGuard CLI on a public GitHub repo URL
function Run-Scan {
    param(
        [string]$RepoFullName
    )
    $repoUrl = "https://github.com/$RepoFullName"
    Write-Host "Running RepoGuard CLI on $repoUrl ..."

    $safeName = $RepoFullName -replace '/', '_'
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $logFile = Join-Path $reportsPath "${safeName}_${timestamp}.log"

    Write-Host "Saving scan output to $logFile ..."
    npx tsx src/cli.ts $repoUrl 2>&1 | Tee-Object -FilePath $logFile | Out-Host

    return $logFile
}

# Main scanning loop
Write-Host "=== Batch Scan Started ==="
Write-Host "MaxRepos: $MaxRepos, DelaySeconds: $DelaySeconds"
Write-Host "Scanning $MaxRepos of $($repos.Length) repos"
Write-Host ""

$reposScanned = 0
$reposFailed = 0

foreach ($repo in $reposToScan) {
    if ($reposScanned -ge $MaxRepos) {
        break
    }

    Write-Host "----------------------------------------"
    Write-Host "Scanning repository: $repo"
    Write-Host "----------------------------------------"

    # Run RepoGuard scan with retry limit (max 2 attempts)
    $retryCount = 0
    $scanSuccess = $false

    while ($retryCount -lt 2 -and -not $scanSuccess) {
        $retryCount++
        Write-Host "Scan attempt $retryCount/2 for $repo ..."

        $logFile = Run-Scan -RepoFullName $repo

        # Check if log file was created and has content
        if (Test-Path $logFile) {
            $logSize = (Get-Content $logFile).Count
            if ($logSize -gt 0) {
                Write-Host "Scan attempt $retryCount/2 completed successfully for $repo"
                $scanSuccess = $true
            } else {
                Write-Warning "Scan attempt $retryCount/2 produced empty output for $repo"
                Remove-Item -Path $logFile -ErrorAction SilentlyContinue
            }
        } else {
            Write-Warning "Scan attempt $retryCount/2 failed to produce log file for $repo"
        }

        if ($retryCount -lt 2 -and -not $scanSuccess) {
            Write-Host "Retrying in 30 seconds..."
            Start-Sleep -Seconds 30
        }
    }

    if (-not $scanSuccess) {
        Write-Error "All 2 scan attempts failed for $repo"
        $reposFailed++
    }

    $reposScanned++

    # Delay between scans (unless this is the last repo)
    if ($reposScanned -lt $MaxRepos) {
        Write-Host "Waiting $DelaySeconds seconds before next scan..."
        Start-Sleep -Seconds $DelaySeconds
    }
}

Write-Host ""
Write-Host "=== Batch Scan Complete ==="
Write-Host "Scanned $reposScanned repositories"
if ($reposFailed -gt 0) {
    Write-Host "Failed: $reposFailed repositories"
}
Write-Host "Report files saved to: $reportsPath"
