param(
    [string]$BaseUrl = "http://localhost:8080/api/v1",
    [switch]$ExcludeCallHistory
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$BackupDir = Join-Path $RepoRoot "database\backup"
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

$includeHistory = (-not $ExcludeCallHistory).ToString().ToLower()
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$outFile = Join-Path $BackupDir "ecms_backup_$timestamp.json"

Write-Host "Exporting backup from $BaseUrl ..."
$payload = Invoke-RestMethod -Uri "$BaseUrl/backup/export?includeCallHistory=$includeHistory" -Method Get
$payload | ConvertTo-Json -Depth 10 | Set-Content -Path $outFile -Encoding UTF8
Write-Host "Backup saved to: $outFile"
