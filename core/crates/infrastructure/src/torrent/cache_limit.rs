use std::fs;
use std::path::{Path, PathBuf};
use std::time::SystemTime;

pub const DEFAULT_CACHE_BYTES: u64 = 2 * 1024 * 1024 * 1024;

fn size_of(path: &Path) -> u64 {
    let Ok(meta) = fs::symlink_metadata(path) else {
        return 0;
    };
    if !meta.is_dir() {
        return meta.len();
    }
    fs::read_dir(path)
        .map(|entries| entries.flatten().map(|entry| size_of(&entry.path())).sum())
        .unwrap_or(0)
}

fn changed_at(path: &Path) -> SystemTime {
    fs::metadata(path)
        .and_then(|meta| meta.modified())
        .unwrap_or(SystemTime::UNIX_EPOCH)
}

pub fn trim_cache(folder: &Path, limit: u64) -> Vec<PathBuf> {
    let Ok(entries) = fs::read_dir(folder) else {
        return Vec::new();
    };
    let mut items: Vec<(SystemTime, u64, PathBuf)> = entries
        .flatten()
        .map(|entry| entry.path())
        .filter(|path| path.is_dir())
        .map(|path| (changed_at(&path), size_of(&path), path))
        .collect();
    items.sort_by_key(|(changed, _, _)| *changed);
    let mut total: u64 = items.iter().map(|(_, size, _)| size).sum();
    let mut removed = Vec::new();
    for (_, size, path) in items {
        if total <= limit {
            break;
        }
        if fs::remove_dir_all(&path).is_ok() {
            total = total.saturating_sub(size);
            removed.push(path);
        }
    }
    removed
}

#[cfg(test)]
mod tests {
    use std::time::Duration;

    use super::trim_cache;

    #[test]
    fn the_oldest_torrents_go_first_until_the_cache_fits() {
        let root = std::env::temp_dir().join(format!("kolektaku-cache-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&root);
        for (name, size) in [("old", 600), ("middle", 300), ("new", 300)] {
            let folder = root.join(name);
            std::fs::create_dir_all(&folder).unwrap();
            std::fs::write(folder.join("part.mkv"), vec![0u8; size]).unwrap();
            std::thread::sleep(Duration::from_millis(30));
        }
        let removed = trim_cache(&root, 700);
        assert_eq!(removed.len(), 1);
        assert!(removed[0].ends_with("old"));
        assert!(root.join("new").exists() && root.join("middle").exists());
        assert!(trim_cache(&root, 700).is_empty());
        let _ = std::fs::remove_dir_all(&root);
    }
}
