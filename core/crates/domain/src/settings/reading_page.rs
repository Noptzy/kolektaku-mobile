use super::keyed::keyed_enum;

keyed_enum! {
    ComicView {
        Scroll => "scroll",
        Single => "single",
        Double => "double",
    } default Scroll
}

keyed_enum! {
    ComicDirection {
        LeftToRight => "ltr",
        RightToLeft => "rtl",
    } default LeftToRight
}

keyed_enum! {
    ReadingFace {
        Sans => "sans",
        Serif => "serif",
    } default Sans
}

keyed_enum! {
    ReadingPaper {
        Dark => "dark",
        Cream => "cream",
        Light => "light",
    } default Dark
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reading_starts_the_way_it_always_did() {
        assert_eq!(ComicView::default(), ComicView::Scroll);
        assert_eq!(ComicDirection::default(), ComicDirection::LeftToRight);
        assert_eq!(ReadingFace::default(), ReadingFace::Sans);
        assert_eq!(ReadingPaper::default(), ReadingPaper::Dark);
    }

    #[test]
    fn every_choice_round_trips_through_its_key() {
        for view in [ComicView::Scroll, ComicView::Single, ComicView::Double] {
            assert_eq!(ComicView::parse(view.key()), Some(view));
        }
        for side in [ComicDirection::LeftToRight, ComicDirection::RightToLeft] {
            assert_eq!(ComicDirection::parse(side.key()), Some(side));
        }
        for face in [ReadingFace::Sans, ReadingFace::Serif] {
            assert_eq!(ReadingFace::parse(face.key()), Some(face));
        }
        for paper in [ReadingPaper::Dark, ReadingPaper::Cream, ReadingPaper::Light] {
            assert_eq!(ReadingPaper::parse(paper.key()), Some(paper));
        }
        assert_eq!(ComicView::parse("sideways"), None);
    }
}
