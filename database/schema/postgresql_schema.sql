-- Emergency Contact Management System (ECMS)
-- PostgreSQL Schema (v1.0)
-- Target: Localhost PostgreSQL 15+

CREATE TABLE IF NOT EXISTS contact_categories (
    id              BIGSERIAL PRIMARY KEY,
    name            VARCHAR(80) NOT NULL UNIQUE,
    description     TEXT,
    color_hex       VARCHAR(7) NOT NULL DEFAULT '#1E40AF',
    icon_name       VARCHAR(40) NOT NULL DEFAULT 'label',
    conference_link VARCHAR(500),
    is_system       BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS contacts (
    id                BIGSERIAL PRIMARY KEY,
    name              VARCHAR(120) NOT NULL,
    phone_number      VARCHAR(30) NOT NULL,
    alt_phone_number  VARCHAR(30),
    category_id       BIGINT NOT NULL REFERENCES contact_categories(id) ON DELETE RESTRICT,
    relationship      VARCHAR(80) NOT NULL,
    address           TEXT,
    description       TEXT,
    is_favorite       BOOLEAN NOT NULL DEFAULT FALSE,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_contacts_name_nonempty CHECK (LENGTH(TRIM(name)) > 0),
    CONSTRAINT chk_contacts_phone_nonempty CHECK (LENGTH(TRIM(phone_number)) >= 3)
);

CREATE INDEX IF NOT EXISTS idx_contacts_name ON contacts (LOWER(name));
CREATE INDEX IF NOT EXISTS idx_contacts_phone ON contacts (phone_number);
CREATE INDEX IF NOT EXISTS idx_contacts_category_id ON contacts (category_id);
CREATE INDEX IF NOT EXISTS idx_contacts_updated_at ON contacts (updated_at DESC);

CREATE TABLE IF NOT EXISTS call_history (
    id                      BIGSERIAL PRIMARY KEY,
    contact_id              BIGINT REFERENCES contacts(id) ON DELETE SET NULL,
    contact_name_snapshot   VARCHAR(120) NOT NULL,
    phone_number            VARCHAR(30) NOT NULL,
    called_at               TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    platform                VARCHAR(30) NOT NULL,
    calling_method          VARCHAR(40) NOT NULL,
    call_status             VARCHAR(30) NOT NULL,
    notes                   TEXT,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_call_platform CHECK (platform IN ('ANDROID', 'IOS', 'WINDOWS', 'MACOS', 'LINUX', 'WEB', 'UNKNOWN')),
    CONSTRAINT chk_call_method CHECK (calling_method IN ('NATIVE_DIALER', 'TEL_LINK', 'SIP_URI', 'VOIP_APP', 'MANUAL_COPY')),
    CONSTRAINT chk_call_status CHECK (call_status IN ('INITIATED', 'HANDED_OFF', 'COMPLETED', 'FAILED', 'CANCELLED', 'UNSUPPORTED'))
);

CREATE INDEX IF NOT EXISTS idx_call_history_contact_id ON call_history (contact_id);
CREATE INDEX IF NOT EXISTS idx_call_history_called_at ON call_history (called_at DESC);

CREATE TABLE IF NOT EXISTS app_settings (
    setting_key     VARCHAR(100) PRIMARY KEY,
    setting_value   TEXT NOT NULL,
    value_type      VARCHAR(20) NOT NULL DEFAULT 'STRING',
    description     TEXT,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_setting_value_type CHECK (value_type IN ('STRING', 'BOOLEAN', 'INTEGER', 'JSON'))
);

CREATE TABLE IF NOT EXISTS audit_logs (
    id              BIGSERIAL PRIMARY KEY,
    action          VARCHAR(60) NOT NULL,
    entity_type     VARCHAR(40) NOT NULL,
    entity_id       VARCHAR(60),
    actor           VARCHAR(80) NOT NULL DEFAULT 'local-user',
    details         TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_entity ON audit_logs (entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_action ON audit_logs (action);
