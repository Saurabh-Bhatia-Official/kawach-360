# ECMS Backend (Spring Boot 3.4)

Standalone localhost REST API for the Emergency Contact Management System.

## Prerequisites
- Java 21+ (or newer JDK; bytecode targets Java 21)
- Maven 3.9+
- PostgreSQL 15+ (default profile) OR SQLite (optional `sqlite` profile)

## Run with PostgreSQL (default)
```bash
export DB_HOST=localhost
export DB_PORT=5432
export DB_NAME=ecms_db
export DB_USERNAME=ecms_user
export DB_PASSWORD=your_local_password
mvn spring-boot:run
```

## Run with SQLite (single-device alternative)
```bash
mvn spring-boot:run -Dspring-boot.run.profiles=sqlite
```

## Optional LAN Access (for mobile devices on the same Wi-Fi)
```bash
SERVER_ADDRESS=0.0.0.0 ECMS_CORS_ORIGINS=http://localhost:3000,http://192.168.x.x:3000 mvn spring-boot:run
```

## Optional API Key Protection
Set `ECMS_ENFORCE_API_KEY=true` and `ECMS_API_KEY=<secret>` to require the `X-API-Key` header on all `/api/v1/*` endpoints except `/api/v1/health`.

## Base URL
`http://localhost:8080/api/v1`

## Important Safety Note
Calling endpoints strictly operate on **one** contact per user-initiated request (`POST /api/v1/contacts/{id}/call`). Bulk or automatic emergency calling is intentionally excluded.
