CREATE TABLE detail_snapshot (
    kind TEXT NOT NULL,
    media_key TEXT NOT NULL,
    view TEXT NOT NULL,
    fetched_at INTEGER NOT NULL,
    PRIMARY KEY (kind, media_key)
);
CREATE TABLE units_snapshot (
    media_key TEXT PRIMARY KEY,
    units TEXT NOT NULL
);
