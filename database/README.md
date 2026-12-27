# Emergency Contact Management System — Database Design

- `schema/postgresql_schema.sql`: Canonical schema for localhost PostgreSQL 15+ server deployments.
- `schema/sqlite_schema.sql`: Equivalent schema for optional single-device SQLite deployments.
- `migrations/V1__init_schema.sql`: Flyway migration creating core tables (`contact_categories`, `contacts`, `call_history`, `app_settings`, `audit_logs`).
- `migrations/V2__seed_defaults.sql`: Seeds default categories and application settings without pre-populating any phone numbers.
- `backup/`: Target folder for local database dumps (ignored by git).
