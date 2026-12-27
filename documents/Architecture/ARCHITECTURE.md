# Kawach 360 — System Architecture (v2.0)

```mermaid
flowchart TD
    UI["Kawach 360 Flutter UI"] --> State["AppState + Pre-Indexed Search Cache"]
    State --> LocalStore["Persistent Local Store (web localStorage / atomic JSON file)"]
    State --> Calling["CallingService (tel: / sip: / VoIP / Conference Bridge)"]
    State --> Backup["JSON Backup & Restore"]
    State -. "Opt-in via backend.sync_enabled" .-> Backend["Spring Boot 3.4 REST API (Optional)"]
    Backend --> DB["SQLite (default) / PostgreSQL (optional)"]
```

## Core Principles (v2.0)
1. **Speed First:** Startup reads only local storage (`initialize()` never awaits HTTP). Pre-indexed lowercase search fields keep search sub-millisecond in memory. Lists use virtualized builders (`ListView.builder` / `GridView.builder`).
2. **Offline First:** All core features run standalone with zero internet or backend requirement. Optional backend sync (`backend.sync_enabled`) defaults to `false`.
3. **Lightweight First:** No runtime CDN fonts, no background polling timers, minimal third-party dependencies.
4. **Honest Call Status:** Distinguishes `HANDED_OFF` (dialer/app opened) from `COMPLETED` (reliably confirmed or manually marked by user).
