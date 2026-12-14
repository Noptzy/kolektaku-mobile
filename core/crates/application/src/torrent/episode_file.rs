use domain::torrent::{EpisodeSpan, TorrentFile};

use super::release_title::parse_release_title;

const VIDEO_ENDINGS: [&str; 2] = [".mkv", ".mp4"];

pub fn is_video(file: &TorrentFile) -> bool {
    let lower = file.path.to_lowercase();
    VIDEO_ENDINGS.iter().any(|ending| lower.ends_with(ending))
}

fn file_name(path: &str) -> &str {
    path.rsplit(['/', '\\']).next().unwrap_or(path)
}

pub fn episode_file(files: &[TorrentFile], episode: u32) -> Option<&TorrentFile> {
    let videos: Vec<&TorrentFile> = files.iter().filter(|file| is_video(file)).collect();
    if let [only] = videos.as_slice() {
        let span = parse_release_title(file_name(&only.path)).episodes;
        return span
            .is_none_or(|span| span.covers(episode))
            .then_some(*only);
    }
    videos.into_iter().find(|file| {
        parse_release_title(file_name(&file.path)).episodes == Some(EpisodeSpan::Single(episode))
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn file(path: &str) -> TorrentFile {
        TorrentFile {
            path: path.into(),
            size_bytes: 1,
        }
    }

    #[test]
    fn the_episode_is_found_inside_a_batch() {
        let files = vec![
            file("Show/[Grp] Show - 01 [1080p].mkv"),
            file("Show/[Grp] Show - 02 [1080p].mkv"),
            file("Show/Extras/[Grp] Show - NCOP [1080p].mkv"),
            file("Show/fonts/a.ttf"),
        ];
        assert_eq!(episode_file(&files, 2).unwrap().path, files[1].path);
        assert!(episode_file(&files, 3).is_none());
    }

    #[test]
    fn a_single_video_is_the_episode_unless_it_names_another() {
        let one = vec![file("[Grp] Show - 05 [1080p].mkv"), file("readme.txt")];
        assert!(episode_file(&one, 5).is_some());
        assert!(episode_file(&one, 6).is_none());
        let unnamed = vec![file("movie.mkv")];
        assert!(episode_file(&unnamed, 1).is_some());
    }
}
