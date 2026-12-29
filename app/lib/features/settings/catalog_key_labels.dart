import '../../src/rust/dto/catalog_keys.dart';

const tmdbNotice =
    'This application uses TMDB and the TMDB APIs but is not endorsed, '
    'certified, or otherwise approved by TMDB.';

typedef CatalogKeyCopy = ({
  String title,
  String gives,
  String keyName,
  String page,
});

CatalogKeyCopy catalogKeyCopy(CatalogServiceDto service) => switch (service) {
  CatalogServiceDto.tmdb => (
    title: 'TMDB',
    gives:
        'Thumbnail dan judul episode, sinopsis bahasa Indonesia, trailer, '
        'dan layanan resmi di Indonesia.',
    keyName: 'API Read Access Token',
    page: 'https://www.themoviedb.org/settings/api',
  ),
  CatalogServiceDto.mal => (
    title: 'MyAnimeList',
    gives: 'Sinopsis anime dan data yang belum ada di AniList.',
    keyName: 'Client ID',
    page: 'https://myanimelist.net/apiconfig',
  ),
};

bool keyIsSet(CatalogKeysDto keys, CatalogServiceDto service) =>
    switch (service) {
      CatalogServiceDto.tmdb => keys.tmdb,
      CatalogServiceDto.mal => keys.mal,
    };

String catalogKeySummary(CatalogKeysDto? keys) {
  final active = [
    for (final service in CatalogServiceDto.values)
      if (keys != null && keyIsSet(keys, service))
        catalogKeyCopy(service).title,
  ];
  return active.isEmpty ? 'Kunci belum diisi' : active.join(' · ');
}

String verdictMessage(KeyVerdictDto verdict, CatalogServiceDto service) {
  final copy = catalogKeyCopy(service);
  return switch (verdict) {
    KeyVerdictDto.accepted => 'Kunci ${copy.title} aktif.',
    KeyVerdictDto.rejected =>
      '${copy.title} menolak kunci ini. Pastikan yang disalin adalah '
          '${copy.keyName}.',
    KeyVerdictDto.unchecked =>
      'Kunci disimpan, tapi belum bisa diperiksa karena ${copy.title} tidak '
          'terjangkau.',
  };
}
