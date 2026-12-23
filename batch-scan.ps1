param(
    [int]$MaxRepos = -1,
    [int]$DelaySeconds = 720,
    [switch]$TestMode
)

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

if ($TestMode) {
    $MaxRepos = 2
    $DelaySeconds = 10
}

if ($MaxRepos -le 0 -or $MaxRepos -gt $repos.Length) {
    $MaxRepos = $repos.Length
}
$reposToScan = @($repos)[0..($MaxRepos - 1)]

$repoRoot = "A:\Projects\my-night-shift"
$reportsPath = Join-Path $repoRoot "reports"
if (-not (Test-Path $reportsPath)) {
    New-Item -ItemType Directory -Path $reportsPath -Force | Out-Null
}
$checkpointPath = Join-Path $reportsPath "batch-checkpoint.json"

function Load-Checkpoint {
    param([string]$Path)
    if (Test-Path $Path) {
        try {
            $data = Get-Content $Path -Raw | ConvertFrom-Json
            if ($data) { return @($data) }
        } catch {}
    }
    return @()
}

function Save-Checkpoint {
    param([string]$Path, [array]$Completed)
    $Completed | ConvertTo-Json | Set-Content -Path $Path -Encoding UTF8
}

function Run-Scan {
    param([string]$RepoFullName)
    $repoUrl = "https://github.com/$RepoFullName"
    Write-Host "Running RepoGuard CLI on $repoUrl ..."

    $safeName = $RepoFullName -replace '/', '_'
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $logFile = Join-Path $reportsPath "${safeName}_${timestamp}.log"

    Write-Host "Saving scan output to $logFile ..."
    npx tsx src/cli.ts $repoUrl 2>&1 | Tee-Object -FilePath $logFile | Out-Host
    return $logFile
}

Write-Host "=== Batch Scan Started ==="
Write-Host "MaxRepos: $MaxRepos, DelaySeconds: $DelaySeconds"
Write-Host "Scanning $MaxRepos of $($repos.Length) repos`n"

$reposScanned = 0
$reposFailed = 0

foreach ($repo in $reposToScan) {
    $completedRepos = Load-Checkpoint -Path $checkpointPath
    if ($completedRepos -contains $repo) {
        Write-Host "[Batch] Skipping already completed repo: $repo"
        $reposScanned++
        continue
    }

    Write-Host "----------------------------------------"
    Write-Host "Scanning repository: $repo"
    Write-Host "----------------------------------------"

    $retryCount = 0
    $scanSuccess = $false

    while ($retryCount -lt 2 -and -not $scanSuccess) {
        $retryCount++
        Write-Host "Scan attempt $retryCount/2 for $repo ..."
        $logFile = Run-Scan -RepoFullName $repo

        if (Test-Path $logFile) {
            $logSize = (Get-Content $logFile).Count
            if ($logSize -gt 0) {
                Write-Host "Scan attempt $retryCount/2 completed successfully for $repo"
                $scanSuccess = $true
                $completedRepos += $repo
                Save-Checkpoint -Path $checkpointPath -Completed $completedRepos
            } else {
                Write-Warning "Scan attempt $retryCount/2 produced empty output for $repo"
                Remove-Item -Path $logFile -ErrorAction SilentlyContinue
            }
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
    if ($reposScanned -lt $MaxRepos) {
        Write-Host "Waiting $DelaySeconds seconds before next scan..."
        Start-Sleep -Seconds $DelaySeconds
    }
}

Write-Host "`n=== Batch Scan Complete ==="
Write-Host "Scanned $reposScanned repositories"
if ($reposFailed -gt 0) { Write-Host "Failed: $reposFailed repositories" }
Write-Host "Report files saved to: $reportsPath"