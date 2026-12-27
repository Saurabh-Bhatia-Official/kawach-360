param(
    [ValidateSet("sqlite", "postgres")]
    [string]$Profile = "sqlite",
    [int]$Port = 8080,
    [string]$BindAddress = "127.0.0.1"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$BackendDir = Join-Path $RepoRoot "backend"

if (-not (Get-Command mvn -ErrorAction SilentlyContinue)) {
    Write-Error "Maven (mvn) is required to run the Spring Boot backend. Please install Maven 3.9+ and ensure it is on PATH."
}

$env:SERVER_PORT = "$Port"
$env:SERVER_ADDRESS = $BindAddress
$env:SPRING_PROFILES_ACTIVE = $Profile

Push-Location $BackendDir
try {
    Write-Host "Starting ECMS Backend (profile=$Profile, http://${BindAddress}:${Port}/api/v1)..."
    mvn spring-boot:run "-Dspring-boot.run.profiles=$Profile"
} finally {
    Pop-Location
}
