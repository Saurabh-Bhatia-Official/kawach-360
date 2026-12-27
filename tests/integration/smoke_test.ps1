param(
    [string]$BaseUrl = "http://localhost:8080/api/v1"
)

$ErrorActionPreference = "Stop"

Write-Host "1. Checking health..."
$health = Invoke-RestMethod -Uri "$BaseUrl/health" -Method Get
if ($health.status -ne "UP") { throw "Backend health check failed" }
Write-Host "   OK (db mode: $($health.databaseMode))"

Write-Host "2. Fetching categories..."
$categories = Invoke-RestMethod -Uri "$BaseUrl/categories" -Method Get
if ($categories.Count -lt 1) { throw "No categories returned" }
$catId = $categories[0].id
Write-Host "   OK ($($categories.Count) categories)"

Write-Host "3. Creating test contact..."
$body = @{
    name = "Smoke Test Contact"
    phoneNumber = "+1 555 010 9999"
    altPhoneNumber = "555-010-8888"
    categoryId = $catId
    relationship = "Verification"
    address = "Localhost"
    description = "Temporary integration smoke test contact"
    favorite = $false
} | ConvertTo-Json
$created = Invoke-RestMethod -Uri "$BaseUrl/contacts" -Method Post -ContentType "application/json" -Body $body
$contactId = $created.id
Write-Host "   OK (contact id: $contactId)"

Write-Host "4. Initiating single call log..."
$callBody = @{
    platform = "WINDOWS"
    preferredMethod = "TEL_LINK"
    useAlternativeNumber = $false
    notes = "Integration smoke test"
} | ConvertTo-Json
$callRes = Invoke-RestMethod -Uri "$BaseUrl/contacts/$contactId/call" -Method Post -ContentType "application/json" -Body $callBody
if (-not $callRes.dialUri.StartsWith("tel:")) { throw "Unexpected dialUri: $($callRes.dialUri)" }
Write-Host "   OK (dialUri: $($callRes.dialUri))"

Write-Host "5. Checking dashboard summary..."
$summary = Invoke-RestMethod -Uri "$BaseUrl/dashboard/summary" -Method Get
Write-Host "   OK (contacts: $($summary.totalContacts), calls: $($summary.totalCalls))"

Write-Host "6. Cleaning up test contact and call entry..."
Invoke-RestMethod -Uri "$BaseUrl/call-history/$($callRes.callHistoryId)" -Method Delete | Out-Null
Invoke-RestMethod -Uri "$BaseUrl/contacts/$contactId" -Method Delete | Out-Null
Write-Host "ALL INTEGRATION SMOKE TESTS PASSED."
