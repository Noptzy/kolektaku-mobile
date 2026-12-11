CREATE TABLE home_snapshot (
    kind TEXT NOT NULL,
    part TEXT NOT NULL,
    payload TEXT NOT NULL,
    fetched_at INTEGER NOT NULL,
    PRIMARY KEY (kind, part)
);
