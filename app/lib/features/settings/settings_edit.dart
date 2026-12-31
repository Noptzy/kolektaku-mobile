import '../../src/rust/dto/settings.dart';

extension SettingsEdit on SettingsDto {
  SettingsDto copyWith({
    String? Function()? animeSource,
    HomeFocusDto? homeFocus,
    SubtitleLanguageDto? subtitleLanguage,
    SubtitleSizeDto? subtitleSize,
    SubtitleColorDto? subtitleColor,
    SubtitleEdgeDto? subtitleEdge,
    SubtitleBoxColorDto? subtitleBoxColor,
    SubtitleBoxOpacityDto? subtitleBoxOpacity,
    QualityDto? quality,
    bool? autoNext,
    bool? autoSkip,
    String? accent,
    TranslationLanguageDto? translation,
    ReadingSizeDto? readingSize,
    ReadingSpacingDto? readingSpacing,
    bool? continuousReading,
    VoiceLanguageDto? voice,
    bool? glassEffect,
    ComicViewDto? comicView,
    ComicDirectionDto? comicDirection,
    ReadingFaceDto? readingFace,
    ReadingPaperDto? readingPaper,
    PictureLightDto? pictureLight,
  }) => SettingsDto(
    animeSource: animeSource == null ? this.animeSource : animeSource(),
    homeFocus: homeFocus ?? this.homeFocus,
    subtitleLanguage: subtitleLanguage ?? this.subtitleLanguage,
    subtitleSize: subtitleSize ?? this.subtitleSize,
    subtitleColor: subtitleColor ?? this.subtitleColor,
    subtitleEdge: subtitleEdge ?? this.subtitleEdge,
    subtitleBoxColor: subtitleBoxColor ?? this.subtitleBoxColor,
    subtitleBoxOpacity: subtitleBoxOpacity ?? this.subtitleBoxOpacity,
    quality: quality ?? this.quality,
    autoNext: autoNext ?? this.autoNext,
    autoSkip: autoSkip ?? this.autoSkip,
    accent: accent ?? this.accent,
    translation: translation ?? this.translation,
    readingSize: readingSize ?? this.readingSize,
    readingSpacing: readingSpacing ?? this.readingSpacing,
    continuousReading: continuousReading ?? this.continuousReading,
    voice: voice ?? this.voice,
    glassEffect: glassEffect ?? this.glassEffect,
    comicView: comicView ?? this.comicView,
    comicDirection: comicDirection ?? this.comicDirection,
    readingFace: readingFace ?? this.readingFace,
    readingPaper: readingPaper ?? this.readingPaper,
    pictureLight: pictureLight ?? this.pictureLight,
  );

  SettingsDto withAnimeSource(String? source) =>
      copyWith(animeSource: () => source);

  SettingsDto withSubtitleLookOf(SettingsDto other) => copyWith(
    subtitleSize: other.subtitleSize,
    subtitleColor: other.subtitleColor,
    subtitleEdge: other.subtitleEdge,
    subtitleBoxColor: other.subtitleBoxColor,
    subtitleBoxOpacity: other.subtitleBoxOpacity,
  );

  bool sameSubtitleLook(SettingsDto other) => withSubtitleLookOf(other) == this;
}
