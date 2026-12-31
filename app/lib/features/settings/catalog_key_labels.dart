import '../../src/rust/dto/catalog_keys.dart';

typedef CatalogKeyCopy = ({
  String title,
  String gives,
  String keyName,
  String page,
  List<String> steps,
});

CatalogKeyCopy catalogKeyCopy(CatalogServiceDto service) => switch (service) {
  CatalogServiceDto.tmdb => (
    title: 'TMDB',
    gives:
        'Thumbnail dan judul episode, sinopsis bahasa Indonesia, trailer, '
        'dan layanan resmi di Indonesia.',
    keyName: 'API Read Access Token',
    page: 'https://www.themoviedb.org/settings/api',
    steps: [
      'Ketuk Ambil kunci, lalu masuk atau daftar akun TMDB. Gratis.',
      'Setujui syaratnya dan isi data yang diminta. Kalau halamannya sulit '
          'dipakai di HP, buka lewat laptop.',
      'Salin API Read Access Token, lalu tempel di bawah.',
    ],
  ),
  CatalogServiceDto.mal => (
    title: 'MyAnimeList',
    gives: 'Sinopsis anime dan data yang belum ada di AniList.',
    keyName: 'Client ID',
    page: 'https://myanimelist.net/apiconfig',
    steps: [
      'Ketuk Ambil kunci, lalu masuk atau daftar akun MyAnimeList. Gratis.',
      'Pilih Create ID. Isi App Type dengan Other dan App Redirect URL '
          'dengan http://localhost/oauth.',
      'Salin Client ID, lalu tempel di bawah.',
    ],
  ),
};

bool keyIsSet(CatalogKeysDto keys, CatalogServiceDto service) =>
    switch (service) {
      CatalogServiceDto.tmdb => keys.tmdb,
      CatalogServiceDto.mal => keys.mal,
    };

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
