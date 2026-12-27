# Software Requirements Specification (SRS) — v1.0

## Functional Requirements
- **FR-01:** Users can manually create, read, update, delete, and search contacts with validated phone numbers (3–15 digits).
- **FR-02:** Contacts belong to a configurable category (`contact_categories`).
- **FR-03:** Every saved contact exposes an individual **Call** button. Bulk/automatic calling endpoints are prohibited.
- **FR-04:** Each call attempt is recorded in `call_history` with a contact name snapshot so deleting a contact never erases past call logs.
- **FR-05:** Dashboard aggregates counts, category breakdown, recently added contacts, and recently called entries.
- **FR-06:** Settings allow configuring platform calling methods, optional confirmation prompt, theme, optional passcode gate, and localhost API URL.
- **FR-07:** Portable JSON backup export and restore (Merge or Replace mode).
- **FR-08:** Security-relevant actions are recorded in `audit_logs`.

## Non-Functional Requirements
- **NFR-01 (Security):** Strict phone/input validation, CORS allow-listing, defensive HTTP headers, optional `X-API-Key` header enforcement, parameterized JPA queries.
- **NFR-02 (Portability):** Works on PostgreSQL 15+ (server mode) and SQLite (single-device mode).
- **NFR-03 (Responsiveness):** Adaptive Flutter layout for mobile (< 880px bottom bar) and desktop/web (≥ 880px navigation rail).
- **NFR-04 (Local-First):** No external CDN fonts, analytics, or cloud services required at runtime.
