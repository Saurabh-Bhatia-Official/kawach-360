# Integration Tests

Run `smoke_test.ps1` (Windows PowerShell) against a running localhost backend at `http://localhost:8080/api/v1` to verify:
1. Health check
2. Categories list
3. Contact creation, lookup, update, and deletion
4. Individual call initiation (`POST /api/v1/contacts/{id}/call`)
5. Call history persistence & dashboard summary
6. JSON backup export
