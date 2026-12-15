use domain::media::EpisodeInfo;

pub fn merge_pictures(listed: Vec<EpisodeInfo>, pictured: Vec<EpisodeInfo>) -> Vec<EpisodeInfo> {
    let mut merged = listed;
    for extra in pictured {
        match merged.iter_mut().find(|known| known.number == extra.number) {
            Some(known) => {
                if known.thumbnail_url.is_none() {
                    known.thumbnail_url = extra.thumbnail_url;
                }
                if known.title.trim().is_empty() {
                    known.title = extra.title;
                }
            }
            None => merged.push(extra),
        }
    }
    merged.sort_by(|a, b| a.number.total_cmp(&b.number));
    merged
}

#[cfg(test)]
mod tests {
    use super::*;

    fn info(number: f64, title: &str, picture: Option<&str>) -> EpisodeInfo {
        let mut item = EpisodeInfo::new(number, title);
        item.thumbnail_url = picture.map(str::to_string);
        item
    }

    #[test]
    fn a_missing_picture_or_title_is_filled_and_known_ones_stay() {
        let merged = merge_pictures(
            vec![
                info(1.0, "Mine", None),
                info(2.0, "", Some("https://img.test/own.jpg")),
            ],
            vec![
                info(1.0, "Theirs", Some("https://img.test/1.jpg")),
                info(2.0, "Second", Some("https://img.test/2.jpg")),
                info(3.0, "Third", Some("https://img.test/3.jpg")),
            ],
        );
        assert_eq!(merged.len(), 3);
        assert_eq!(merged[0].title, "Mine");
        assert_eq!(
            merged[0].thumbnail_url.as_deref(),
            Some("https://img.test/1.jpg")
        );
        assert_eq!(merged[1].title, "Second");
        assert_eq!(
            merged[1].thumbnail_url.as_deref(),
            Some("https://img.test/own.jpg")
        );
        assert_eq!(merged[2].number, 3.0);
    }
}
