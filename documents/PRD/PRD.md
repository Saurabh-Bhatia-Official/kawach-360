# Product Requirements Document (PRD)

## Kawach 360 — Emergency Contact Management System (ECMS) — v2.0

**Badges:** Offline-first · Performance-focused · Standalone  
**Document Version:** 2.0  
**Architecture:** Lightweight  
**Deployment:** Localhost / Standalone

---

## 1. Project Overview

**Kawach 360** (Emergency Contact Management System) is a lightweight, high-performance, standalone application designed to manually store, organize, manage, search, and individually call important emergency contact numbers.

The application prioritizes **speed, simplicity, reliability, and low resource consumption**. It works across supported mobile, desktop, and web devices, with or without a backend connection.

### Primary Objectives
1. Open the application within seconds.
2. Provide instant access to emergency contacts.
3. Perform contact searches without noticeable delays.
4. Store contact information locally.
5. Initiate calls through available device capabilities.
6. Work without an internet connection.
7. Consume minimal RAM, CPU, and storage.
8. Avoid unnecessary animations, background processes, and heavy dependencies.

---

## 2. Performance Requirements (Highest Priority)

The software must be optimized for fast execution, including on low-end devices.

| Operation | Target Performance |
|---|---|
| Application startup | Under 2 seconds |
| Dashboard loading | Under 1 second |
| Contact search | Under 100 ms |
| Contact creation | Under 500 ms |
| Contact update | Under 500 ms |
| Category filtering | Under 100 ms |
| Contact details opening | Under 300 ms |
| Local data retrieval | Under 200 ms |

*Targets apply to normal supported devices and should be validated through performance testing.*

### Performance Optimization Rules
- Use lightweight UI components.
- Avoid unnecessary API requests (zero requests in standalone mode).
- Avoid unnecessary database queries.
- Use local storage for primary operations.
- Implement efficient in-memory indexing for contact searches.
- Load only the required data.
- Use virtualized lists (`ListView.builder` / `GridView.builder`) for large contact and history collections.
- Minimize third-party libraries.
- Avoid unnecessary background services.
- Optimize images, fonts, and application assets (no runtime CDN font downloads).
- Prevent memory leaks and unnecessary state updates.

---

## 3. Core Modules

### 3.1 Dashboard
- Total saved contacts.
- Category-wise contact count & quick group call launch.
- Favorite contacts quick access.
- Recently added contacts.
- Recently called contacts.
- Global instant search.
- Quick access to contact details.
- Quick individual calling option.

**Performance requirement:** Dashboard statistics load from local data without waiting for backend responses.

### 3.2 Contact Management
- Add new contact.
- Edit existing contact.
- Delete contact (with confirmation).
- Contact name, primary phone number, optional alternate phone number, category/group selection, relationship, optional address, optional description, mark as favorite.
- Instant search contacts (pre-indexed).
- Filter by category and favorites.
- Sort **Alphabetically (A–Z)** or by **Recently Added**.
- Warn users before saving duplicate entries (matching name or normalized phone number).
- Add and edit category/group names (with optional description, color, and conference bridge/room link).

### 3.3 Calling System
Initiate calls individually by selecting a saved contact.

| Platform | Calling Method |
|---|---|
| Android | Native phone dialer (`tel:`) |
| iOS | Native phone dialer (`tel:`) |
| Web | `tel:` link |
| Windows | Supported calling application or manual copy |
| Linux | Supported SIP/VoIP application or manual copy |
| macOS | Supported calling application or manual copy |

Additional requirements:
- Display the selected contact's name and number before calling (when confirmation is enabled).
- Provide a prominent Call button on every contact card.
- Allow copying phone numbers.
- Handle unsupported calling methods gracefully with clipboard fallback.
- Provide an assisted sequential **Group Call** tab and optional **1-click Conference Bridge / Room Link** (never dials multiple PSTN numbers automatically).
- Never initiate calls automatically.
- Never automatically call multiple contacts.

### 3.4 Call History
Maintain a locally stored record of calling attempts:
- Contact name snapshot.
- Phone number.
- Date and time.
- Device platform.
- Calling method.
- Initiation status (`INITIATED`, `HANDED_OFF`, `COMPLETED`, `CANCELLED`, `FAILED`, `UNSUPPORTED`).
- Optional notes.

**Important:** The application distinguishes between a dialer-opening event (`HANDED_OFF`) and a confirmed completed phone call (`COMPLETED`). A completed call should only be recorded when reliably confirmed or manually marked by the user.

### 3.5 Settings
- Application preferences (theme, compact cards).
- Default calling method per platform.
- Category/group management (add, rename, color, conference link, delete custom empty categories).
- Optional local passcode protection.
- JSON backup and restore (Merge or Replace).
- **Clear application data** (with explicit confirmation).
- **Optional backend API configuration** (disabled by default; standalone mode makes zero network calls).
- **Performance diagnostics** (startup ms, local DB load ms, last search ms, local DB size, record counts).
- Application information.

---

## 4. Offline-First Architecture (Mandatory)

### Standalone Mode (Default)
- All core operations run locally with zero backend/internet dependency.
- Contacts, categories, call history, and settings persist in local storage (`localStorage` on web; atomic local JSON file on desktop/mobile; SQLite default when optional backend runs).
- Contact search, management, backup, and restore work completely offline.
- Calling uses available device capabilities.

### Optional Backend Mode (Opt-In)
The Spring Boot backend is optional and **disabled by default**. When explicitly enabled by the user in Settings, it supports:
- Local SQLite (default) or PostgreSQL server persistence.
- Data synchronization and centralized storage.
- Multi-device LAN access.
- Audit logging and backup APIs.

The application never blocks or displays an error popup if the backend is unavailable.

---

## 5. Technology Stack

| Component | Technology |
|---|---|
| Frontend | Flutter (Web, Desktop, Android, iOS) |
| Local persistence | On-device local store (atomic JSON file / Web `localStorage`) |
| Backend (optional) | Java Spring Boot 3.4 |
| Backend database | SQLite (default) / PostgreSQL (optional) |
| API communication | REST API (`/api/v1`) |
| Backup | Portable JSON |
| Version control | GitHub |

```mermaid
flowchart TD
    UI["Kawach 360 Lightweight UI (Flutter)"] --> State["AppState + Search Index"]
    State --> LocalDB["Local Database Store (Default)"]
    State --> Calling["CallingService (Native Dialer / TEL / SIP / Bridge)"]
    State --> Backup["JSON Backup & Restore"]
    State -. "Opt-in only" .-> Backend["Spring Boot REST API (Optional)"]
    Backend --> SQLite["SQLite (default) / PostgreSQL"]
```

---

## 6. UI/UX Requirements
- Simple, clean, calm dashboard with zero waiting screens for backend servers.
- Large, clearly visible call buttons and top-level **Group Call** tab.
- Minimal navigation (`Home`, `Contacts`, `Group Call`, `History`, `Settings`).
- Fast-loading virtualized contact and history lists.
- Easy-to-read typography and accessible high-contrast controls.
- Responsive layouts with Light and Dark themes.
- Minimal animations.

---

## 7. Security and Data Protection
- Store data locally by default; never transmit contacts to a server without user opt-in.
- Validate all phone numbers and conference bridge URI schemes (`https://`, `http://`, `sip:`, `sips:`, `tel:`).
- Optional local passcode protection.
- Confirm before deleting contacts, deleting history entries, or clearing all application data.
- Restrict backend CORS and support optional `X-API-Key` header protection when backend mode is used.

---

## 8. Explicitly Out of Scope (v2.0)
- Automatic emergency calling.
- Automatic calling of multiple PSTN contacts.
- Automatic emergency number detection.
- Automatic emergency alerts.
- Automatic location tracking.
- Mandatory cloud hosting.
- Mandatory backend connectivity.
- Mandatory user registration.
- Continuous background monitoring.

---

## 9. Testing and Quality Assurance

| Test Area | Expected Result |
|---|---|
| Application startup | Opens quickly without waiting for backend |
| Offline functionality | All core modules work with zero network calls |
| Contact management | CRUD, sort, duplicate warning work correctly |
| Search | Instant indexed results (< 100 ms target) |
| Calling | Correct dialer/calling app opens or clipboard fallback |
| Group Call & Conference | Guided sequential queue & optional 1-click room bridge |
| Backup & Restore | Valid JSON generated and restored accurately |
| Clear Data | Empties local DB cleanly after confirmation |
| Diagnostics | Measures startup, DB load, search latency, and DB size |
| Cross-platform | Correct platform-specific calling and storage behavior |

---

## 10. Acceptance Criteria
- Application launches without backend dependency.
- Dashboard loads directly from local storage with favorite contacts and category counts.
- Contacts can be manually added, edited, deleted, sorted, filtered, and searched instantly.
- Duplicate contact warning protects against accidental duplicate entries.
- Individual calling works where supported with clear dialer-handoff vs completed distinction and clipboard fallback.
- Call history is stored locally with virtualized scrolling.
- JSON backup, restore, and clear-data work locally.
- Works offline without internet or backend.
- Optional backend mode is opt-in and never blocks or shows error popups.
- Performance diagnostics are visible in Settings.

---

## 11. Development Priority Sequence
1. **Phase 1 — Lightweight Foundation:** Initialization, navigation, local storage, diagnostics.
2. **Phase 2 — Contact Management:** CRUD, instant indexed search, category/favorites filter, sort, duplicate warning.
3. **Phase 3 — Calling System:** Platform calling integration, clipboard fallback, guided Group Call, optional conference bridge link.
4. **Phase 4 — Dashboard and History:** Local stats, favorite contacts, recent contacts, virtualized local call history.
5. **Phase 5 — Backup and Settings:** JSON backup/restore, clear data, preferences, passcode gate, performance diagnostics.
6. **Phase 6 — Performance Optimization:** Lazy virtualized lists, search index cache, minimal rebuilds.
7. **Phase 7 — Optional Backend:** Spring Boot API (SQLite default / PostgreSQL optional) enabled only when needed.
