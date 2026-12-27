-- Flyway V2: Default categories and application settings (no pre-populated phone numbers)

INSERT INTO contact_categories (name, description, color_hex, icon_name, is_system)
VALUES
    ('Family', 'Immediate and extended family members', '#0F766E', 'family_restroom', TRUE),
    ('Medical', 'Doctors, hospitals, clinics, and ambulance services', '#DC2626', 'local_hospital', TRUE),
    ('Police & Security', 'Local police stations and security contacts', '#1D4ED8', 'shield', TRUE),
    ('Fire & Rescue', 'Fire department and rescue services', '#EA580C', 'local_fire_department', TRUE),
    ('Workplace', 'Office security, HR, and colleagues', '#4338CA', 'business', TRUE),
    ('Neighbors', 'Trusted nearby residents and building managers', '#0369A1', 'home', TRUE),
    ('Utilities', 'Electricity, gas, water, and roadside assistance', '#CA8A04', 'build', TRUE),
    ('Other', 'Personal or miscellaneous emergency contacts', '#475569', 'label', TRUE)
ON CONFLICT (name) DO NOTHING;

INSERT INTO app_settings (setting_key, setting_value, value_type, description)
VALUES
    ('app.name', 'Kawach 360', 'STRING', 'Application display name'),
    ('app.version', '1.0.0', 'STRING', 'Application version'),
    ('calling.mobile_method', 'NATIVE_DIALER', 'STRING', 'Calling method on Android and iOS'),
    ('calling.desktop_method', 'TEL_LINK', 'STRING', 'Calling method on Windows, macOS, and Linux (TEL_LINK, SIP_URI, VOIP_APP)'),
    ('calling.web_method', 'TEL_LINK', 'STRING', 'Calling method on web browsers (TEL_LINK, SIP_URI)'),
    ('calling.sip_prefix', 'sip:', 'STRING', 'URI prefix used when SIP_URI calling method is selected'),
    ('calling.confirm_before_call', 'true', 'BOOLEAN', 'Ask confirmation before initiating an individual call'),
    ('security.login_enabled', 'false', 'BOOLEAN', 'Enable optional local passcode/login gate'),
    ('ui.default_theme', 'light', 'STRING', 'Preferred UI theme (light, dark, system)'),
    ('ui.compact_cards', 'false', 'BOOLEAN', 'Use compact contact card layout'),
    ('backup.include_call_history', 'true', 'BOOLEAN', 'Include call history in JSON backup exports'),
    ('backup.include_audit_logs', 'false', 'BOOLEAN', 'Include audit logs in JSON backup exports')
ON CONFLICT (setting_key) DO NOTHING;
