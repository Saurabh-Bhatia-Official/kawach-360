-- Emergency Contact Management System (ECMS)
-- SQLite Schema (v1.0)
-- Target: Single-device optional local database

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS contact_categories (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    name            TEXT NOT NULL UNIQUE,
    description     TEXT,
    color_hex       TEXT NOT NULL DEFAULT '#1E40AF',
    icon_name       TEXT NOT NULL DEFAULT 'label',
    conference_link TEXT,
    is_system       INTEGER NOT NULL DEFAULT 0,
    created_at      TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    updated_at      TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now'))
);

CREATE TABLE IF NOT EXISTS contacts (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    name              TEXT NOT NULL CHECK (LENGTH(TRIM(name)) > 0),
    phone_number      TEXT NOT NULL CHECK (LENGTH(TRIM(phone_number)) >= 3),
    alt_phone_number  TEXT,
    category_id       INTEGER NOT NULL,
    relationship      TEXT NOT NULL,
    address           TEXT,
    description       TEXT,
    is_favorite       INTEGER NOT NULL DEFAULT 0,
    created_at        TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    updated_at        TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    FOREIGN KEY (category_id) REFERENCES contact_categories(id) ON DELETE RESTRICT
);

CREATE INDEX IF NOT EXISTS idx_contacts_name ON contacts (LOWER(name));
CREATE INDEX IF NOT EXISTS idx_contacts_phone ON contacts (phone_number);
CREATE INDEX IF NOT EXISTS idx_contacts_category_id ON contacts (category_id);
CREATE INDEX IF NOT EXISTS idx_contacts_updated_at ON contacts (updated_at DESC);

CREATE TABLE IF NOT EXISTS call_history (
    id                      INTEGER PRIMARY KEY AUTOINCREMENT,
    contact_id              INTEGER,
    contact_name_snapshot   TEXT NOT NULL,
    phone_number            TEXT NOT NULL,
    called_at               TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    platform                TEXT NOT NULL CHECK (platform IN ('ANDROID', 'IOS', 'WINDOWS', 'MACOS', 'LINUX', 'WEB', 'UNKNOWN')),
    calling_method          TEXT NOT NULL CHECK (calling_method IN ('NATIVE_DIALER', 'TEL_LINK', 'SIP_URI', 'VOIP_APP', 'MANUAL_COPY')),
    call_status             TEXT NOT NULL CHECK (call_status IN ('INITIATED', 'HANDED_OFF', 'COMPLETED', 'FAILED', 'CANCELLED', 'UNSUPPORTED')),
    notes                   TEXT,
    created_at              TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_call_history_contact_id ON call_history (contact_id);
CREATE INDEX IF NOT EXISTS idx_call_history_called_at ON call_history (called_at DESC);

CREATE TABLE IF NOT EXISTS app_settings (
    setting_key     TEXT PRIMARY KEY,
    setting_value   TEXT NOT NULL,
    value_type      TEXT NOT NULL DEFAULT 'STRING' CHECK (value_type IN ('STRING', 'BOOLEAN', 'INTEGER', 'JSON')),
    description     TEXT,
    updated_at      TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now'))
);

CREATE TABLE IF NOT EXISTS audit_logs (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    action          TEXT NOT NULL,
    entity_type     TEXT NOT NULL,
    entity_id       TEXT,
    actor           TEXT NOT NULL DEFAULT 'local-user',
    details         TEXT,
    created_at      TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now'))
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_entity ON audit_logs (entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_action ON audit_logs (action);
