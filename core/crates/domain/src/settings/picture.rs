use super::keyed::keyed_enum;

keyed_enum! {
    PictureLight {
        Auto => "auto",
        Original => "original",
        Bright => "bright",
        Brighter => "brighter",
    } default Auto
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_step_is_read_back_from_its_key() {
        for light in [
            PictureLight::Auto,
            PictureLight::Original,
            PictureLight::Bright,
            PictureLight::Brighter,
        ] {
            assert_eq!(PictureLight::parse(light.key()), Some(light));
        }
        assert_eq!(PictureLight::default(), PictureLight::Auto);
    }
}
