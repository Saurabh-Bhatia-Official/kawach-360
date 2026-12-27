# Localhost Deployment Guide

## Option A — SQLite (Fastest Single-Device Setup)
No external database installation required.
```powershell
.\deployment\scripts\start-backend.ps1 -Profile sqlite
```

## Option B — PostgreSQL (Recommended Local Server Setup)
Start PostgreSQL using your local installation or `deployment/localhost/docker-compose.yml`:
```powershell
docker compose -f deployment/localhost/docker-compose.yml up -d
.\deployment\scripts\start-backend.ps1 -Profile postgres
```

## Start Flutter Web Frontend (port 3000)
```powershell
.\deployment\scripts\start-frontend-web.ps1
```

## Backup Script
```powershell
.\deployment\scripts\backup-api.ps1
```
Saves a timestamped JSON backup to `database/backup/`.
