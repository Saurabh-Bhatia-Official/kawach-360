-- Migration V3: Add optional conference bridge/room link per category group

ALTER TABLE contact_categories
    ADD COLUMN IF NOT EXISTS conference_link VARCHAR(500);
