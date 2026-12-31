import '../../src/rust/dto/downloads.dart';
import '../../src/rust/dto/settings.dart';

typedef Options<T> = List<(T, String)>;

const Options<HomeFocusDto> homeFocusOptions = [
  (HomeFocusDto.anime, 'Anime'),
  (HomeFocusDto.film, 'Film'),
  (HomeFocusDto.manga, 'Komik'),
  (HomeFocusDto.novel, 'Novel'),
];

const Options<SubtitleLanguageDto> languageOptions = [
  (SubtitleLanguageDto.indonesian, 'Indonesia'),
  (SubtitleLanguageDto.english, 'Inggris'),
  (SubtitleLanguageDto.off, 'Mati'),
];

const Options<SubtitleSizeDto> sizeOptions = [
  (SubtitleSizeDto.small, 'Kecil'),
  (SubtitleSizeDto.medium, 'Sedang'),
  (SubtitleSizeDto.large, 'Besar'),
  (SubtitleSizeDto.huge, 'Sangat besar'),
];

const Options<SubtitleColorDto> inkOptions = [
  (SubtitleColorDto.white, 'Putih'),
  (SubtitleColorDto.yellow, 'Kuning'),
  (SubtitleColorDto.green, 'Hijau'),
  (SubtitleColorDto.cyan, 'Biru muda'),
  (SubtitleColorDto.pink, 'Merah muda'),
];

const Options<SubtitleEdgeDto> edgeOptions = [
  (SubtitleEdgeDto.none, 'Tanpa'),
  (SubtitleEdgeDto.shadow, 'Bayangan'),
  (SubtitleEdgeDto.outline, 'Garis tepi'),
];

const Options<SubtitleBoxColorDto> boxInkOptions = [
  (SubtitleBoxColorDto.black, 'Hitam'),
  (SubtitleBoxColorDto.gray, 'Abu-abu'),
  (SubtitleBoxColorDto.navy, 'Biru tua'),
];

const Options<SubtitleBoxOpacityDto> opacityOptions = [
  (SubtitleBoxOpacityDto.off, 'Tanpa latar'),
  (SubtitleBoxOpacityDto.light, 'Tipis'),
  (SubtitleBoxOpacityDto.medium, 'Sedang'),
  (SubtitleBoxOpacityDto.full, 'Penuh'),
];

const Options<QualityDto> qualityOptions = [
  (QualityDto.auto, 'Otomatis'),
  (QualityDto.p1080, '1080p'),
  (QualityDto.p720, '720p'),
  (QualityDto.p480, '480p'),
  (QualityDto.p360, '360p'),
];

const Options<VoiceLanguageDto> voiceOptions = [
  (VoiceLanguageDto.japanese, 'Jepang'),
  (VoiceLanguageDto.english, 'Inggris'),
];

const Options<ComicViewDto> comicViewOptions = [
  (ComicViewDto.scroll, 'Gulir'),
  (ComicViewDto.single, '1 halaman'),
  (ComicViewDto.double, '2 halaman'),
];

const Options<ComicDirectionDto> comicDirectionOptions = [
  (ComicDirectionDto.leftToRight, 'Ke kanan'),
  (ComicDirectionDto.rightToLeft, 'Ke kiri'),
];

const Options<ReadingSizeDto> readingSizeOptions = [
  (ReadingSizeDto.smallest, 'Sangat kecil'),
  (ReadingSizeDto.small, 'Kecil'),
  (ReadingSizeDto.medium, 'Sedang'),
  (ReadingSizeDto.large, 'Besar'),
  (ReadingSizeDto.largest, 'Sangat besar'),
];

const Options<ReadingSpacingDto> readingSpacingOptions = [
  (ReadingSpacingDto.tight, 'Rapat'),
  (ReadingSpacingDto.normal, 'Biasa'),
  (ReadingSpacingDto.loose, 'Renggang'),
];

const Options<ReadingFaceDto> readingFaceOptions = [
  (ReadingFaceDto.sans, 'Polos'),
  (ReadingFaceDto.serif, 'Berkait'),
];

const Options<ReadingPaperDto> readingPaperOptions = [
  (ReadingPaperDto.dark, 'Gelap'),
  (ReadingPaperDto.cream, 'Krem'),
  (ReadingPaperDto.light, 'Terang'),
];

const Options<PictureLightDto> pictureLightOptions = [
  (PictureLightDto.auto, 'Otomatis'),
  (PictureLightDto.original, 'Asli'),
  (PictureLightDto.bright, 'Terang'),
  (PictureLightDto.brighter, 'Lebih terang'),
];

const Options<DownloadSubtitlesDto> saveSubtitleOptions = [
  (DownloadSubtitlesDto.translated, 'Terjemahan'),
  (DownloadSubtitlesDto.original, 'Teks asli'),
  (DownloadSubtitlesDto.off, 'Mati'),
];

const Options<String> saveQualityOptions = [
  ('1080', '1080p'),
  ('720', '720p'),
  ('480', '480p'),
  ('360', '360p'),
  ('auto', 'Terbaik'),
];

const Options<int> torrentCacheOptions = [
  (1024, '1 GB'),
  (2048, '2 GB'),
  (4096, '4 GB'),
];

String labelOf<T>(Options<T> options, T value) {
  for (final option in options) {
    if (option.$1 == value) return option.$2;
  }
  return options.first.$2;
}
