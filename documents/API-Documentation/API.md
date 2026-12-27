# REST API Documentation (`/api/v1`)

Base URL: `http://localhost:8080/api/v1`

Optional header when `ECMS_ENFORCE_API_KEY=true`:
`X-API-Key: <your-local-api-key>`

## Health
- `GET /health` — Server status, version, and active `databaseMode`.

## Dashboard
- `GET /dashboard/summary` — Total contacts, categories, calls, category summary counts, recently added contacts (top 5), recently called entries (top 5).

## Categories
- `GET /categories` — List all categories with contact counts.
- `GET /categories/{id}/contacts` — List contacts in a category ordered favorites-first (for assisted emergency group calling).
- `POST /categories` — Create custom category.
- `PUT /categories/{id}` — Update category.
- `DELETE /categories/{id}` — Delete non-system empty category.

## Contacts
- `GET /contacts?query=&categoryId=` — Search and filter contacts.
- `GET /contacts/{id}` — Fetch contact details.
- `POST /contacts` — Create contact (validates primary & optional alt phone).
- `PUT /contacts/{id}` — Update contact.
- `DELETE /contacts/{id}` — Delete contact (preserves `call_history`).
- `GET /contacts/{id}/call-history` — Call history for one contact.
- `POST /contacts/{id}/call` — Initiate **one** individual call, log it, and return `{ callHistoryId, contactId, contactName, phoneNumber, platform, callingMethod, dialUri, initialStatus, message }`.

## Call History
- `GET /call-history?query=` — Search call logs.
- `POST /call-history` — Record manual call entry.
- `PATCH /call-history/{id}/status` — Update status (`INITIATED`, `HANDED_OFF`, `COMPLETED`, `FAILED`, `CANCELLED`, `UNSUPPORTED`) and optional notes.
- `DELETE /call-history/{id}` — Delete call log entry.

## Settings, Backup & Audit
- `GET /settings` — Key/value map of settings.
- `GET /settings/detailed` — Full setting metadata list.
- `PUT /settings` — Bulk upsert settings (`{ "settings": { "key": "value" } }`).
- `GET /backup/export?includeCallHistory=true` — Export versioned JSON backup.
- `POST /backup/restore?replaceExisting=false` — Restore JSON backup (`MERGE` or `REPLACE`).
- `GET /audit-logs` — Recent 100 audit events.
