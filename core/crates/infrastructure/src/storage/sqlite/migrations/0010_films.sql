CREATE TABLE film_progress (
    kind TEXT NOT NULL,
    film_id INTEGER NOT NULL,
    season INTEGER NOT NULL,
    episode INTEGER NOT NULL,
    title TEXT NOT NULL,
    poster_url TEXT,
    position REAL NOT NULL,
    length REAL NOT NULL,
    updated_at INTEGER NOT NULL,
    PRIMARY KEY (kind, film_id, season, episode)
);
CREATE INDEX film_progress_by_time ON film_progress (updated_at DESC);
