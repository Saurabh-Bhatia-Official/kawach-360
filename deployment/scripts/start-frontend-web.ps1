param(
    [int]$Port = 3000,
    [string]$ApiBaseUrl = "http://localhost:8080/api/v1"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$FrontendDir = Join-Path $RepoRoot "frontend"

Push-Location $FrontendDir
try {
    Write-Host "Fetching Flutter dependencies..."
    flutter pub get
    Write-Host "Launching ECMS Web Frontend on http://localhost:$Port (API: $ApiBaseUrl)..."
    flutter run -d chrome --web-port=$Port "--dart-define=API_BASE_URL=$ApiBaseUrl"
} finally {
    Pop-Location
}
