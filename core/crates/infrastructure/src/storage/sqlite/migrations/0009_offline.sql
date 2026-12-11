CREATE TABLE offline_subtitles (
    download_id INTEGER PRIMARY KEY,
    tracks TEXT NOT NULL
);

CREATE TABLE offline_title (
    kind TEXT NOT NULL,
    media_key TEXT NOT NULL,
    info TEXT NOT NULL,
    cover BLOB,
    PRIMARY KEY (kind, media_key)
);
