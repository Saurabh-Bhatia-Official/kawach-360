# Database Design

Five normalized tables fulfill PRD Section 8:

1. **`contact_categories`** — `id`, `name` (unique), `description`, `color_hex`, `icon_name`, `is_system`, `created_at`, `updated_at`.
2. **`contacts`** — `id`, `name`, `phone_number`, `alt_phone_number`, `category_id` (FK -> `contact_categories`, `ON DELETE RESTRICT`), `relationship`, `address`, `description`, `is_favorite`, `created_at`, `updated_at`.
3. **`call_history`** — `id`, `contact_id` (FK -> `contacts`, `ON DELETE SET NULL`), `contact_name_snapshot`, `phone_number`, `called_at`, `platform`, `calling_method`, `call_status`, `notes`, `created_at`.
4. **`app_settings`** — `setting_key` (PK), `setting_value`, `value_type`, `description`, `updated_at`.
5. **`audit_logs`** — `id`, `action`, `entity_type`, `entity_id`, `actor`, `details`, `created_at`.

Canonical scripts live in `database/schema/` and Flyway migrations in `database/migrations/` (mirrored in `backend/src/main/resources/db/migration/`).
