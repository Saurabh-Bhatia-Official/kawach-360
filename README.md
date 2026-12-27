# Kawach 360 (ECMS v2.0)

A lightweight, **offline-first**, performance-focused **Emergency Contact Management System** built with **Flutter** (Web, Mobile, Desktop). All core features work immediately without internet or a backend; the **Java Spring Boot** REST API (`SQLite` default / `PostgreSQL` optional) is completely **optional and opt-in**.

> **Safety Guarantee:** Contacts are entered manually and calls are initiated **individually** one tap at a time (or via a user-configured conference bridge/room link). Automatic PSTN calling, bulk dialing, and automatic emergency number detection are explicitly out of scope.

## Folder Structure
```text
├── frontend/          # Flutter client (web, mobile, desktop, assets)
├── backend/           # Java Spring Boot 3.4 REST API server
├── database/          # PostgreSQL & SQLite schemas, Flyway migrations, backup folder
├── documents/         # PRD, SRS, Architecture, API, DB Design, UI/UX, Testing, Deployment
├── tests/             # Test guides & localhost integration smoke test script
├── deployment/        # Localhost env config, docker-compose (optional), helper scripts
└── README.md
```

## Default Localhost URLs
| Component | URL |
|---|---|
| Frontend (Web) | http://localhost:3000 |
| Backend | http://localhost:8080 |
| API Base URL | http://localhost:8080/api/v1 |
| PostgreSQL | localhost:5432 |

> **Mobile Access:** Phones/tablets accessing a backend hosted on your computer must use your computer's reachable LAN IP (e.g. `http://192.168.1.42:8080/api/v1`), not `localhost`.

## Quick Start

### 1. Start the Backend
With **SQLite** (zero external DB setup):
```powershell
.\deployment\scripts\start-backend.ps1 -Profile sqlite
```
With **PostgreSQL** (default):
```powershell
.\deployment\scripts\start-backend.ps1 -Profile postgres
```

### 2. Start the Frontend (Flutter Web on port 3000)
First time on a machine where native runners aren't generated yet, run from `frontend/`:
```powershell
flutter create --platforms=android,ios,web,windows,macos,linux .
```
Then run:
```powershell
.\deployment\scripts\start-frontend-web.ps1
```

### 3. Run Tests
- Backend: `cd backend && mvn test`
- Frontend: `cd frontend && flutter test`
- Integration smoke test (with backend running): `.\tests\integration\smoke_test.ps1`

### 4. Documentation Index
- [PRD](documents/PRD/PRD.md)
- [SRS](documents/SRS/SRS.md)
- [Architecture](documents/Architecture/ARCHITECTURE.md)
- [API Documentation](documents/API-Documentation/API.md)
- [Database Design](documents/Database-Design/DATABASE.md)
- [UI/UX Notes](documents/UI-UX/UI_UX.md)
- [Testing Guide](documents/Testing/TESTING.md)
- [Deployment Guide](documents/Deployment/DEPLOYMENT.md)
