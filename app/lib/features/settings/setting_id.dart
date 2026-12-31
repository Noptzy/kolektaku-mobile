import 'settings_pages.dart';

enum SettingId {
  voice(SettingsPage.watching, 'Suara'),
  subtitle(SettingsPage.watching, 'Subtitle'),
  translation(SettingsPage.watching, 'Terjemahan otomatis'),
  quality(SettingsPage.watching, 'Kualitas'),
  pictureLight(SettingsPage.watching, 'Terang gambar'),
  autoNext(SettingsPage.watching, 'Lanjut episode otomatis'),
  autoSkip(SettingsPage.watching, 'Lewati intro dan outro'),
  subtitleSize(SettingsPage.watching, 'Ukuran', group: 'Tampilan subtitle'),
  subtitleEdge(SettingsPage.watching, 'Tepi', group: 'Tampilan subtitle'),
  subtitleInk(SettingsPage.watching, 'Warna', group: 'Tampilan subtitle'),
  subtitleBox(SettingsPage.watching, 'Latar', group: 'Tampilan subtitle'),
  subtitleBoxInk(
    SettingsPage.watching,
    'Warna latar',
    group: 'Tampilan subtitle',

    under: SettingId.subtitleBox,
  ),
  saveQuality(SettingsPage.watching, 'Kualitas', group: 'Unduhan'),
  saveSubtitle(SettingsPage.watching, 'Subtitle', group: 'Unduhan'),
  comicView(SettingsPage.reading, 'Cara baca', group: 'Komik'),
  comicDirection(SettingsPage.reading, 'Arah', group: 'Komik'),
  continuous(SettingsPage.reading, 'Lanjut chapter otomatis', group: 'Komik'),
  readingSize(SettingsPage.reading, 'Ukuran huruf', group: 'Novel'),
  readingSpacing(SettingsPage.reading, 'Jarak baris', group: 'Novel'),
  readingFace(SettingsPage.reading, 'Jenis huruf', group: 'Novel'),
  readingPaper(SettingsPage.reading, 'Kertas', group: 'Novel'),
  accent(SettingsPage.app, 'Warna'),
  glass(SettingsPage.app, 'Efek kaca'),
  homeFocus(SettingsPage.app, 'Isi Beranda'),
  downloads(SettingsPage.app, 'Daftar unduhan'),
  history(SettingsPage.app, 'Riwayat'),
  welcome(SettingsPage.app, 'Sambutan'),
  animeSources(SettingsPage.app, 'Anime', group: 'Sumber'),
  comicSources(SettingsPage.app, 'Komik', group: 'Sumber'),
  novelSources(SettingsPage.app, 'Novel', group: 'Sumber'),
  torrent(SettingsPage.app, 'Torrent', group: 'Sumber'),
  torrentCache(
    SettingsPage.app,
    'Batas cache',
    group: 'Sumber',

    under: SettingId.torrent,
  ),
  tmdbKey(SettingsPage.app, 'Kunci TMDB', group: 'Sumber'),
  malKey(SettingsPage.app, 'Kunci MyAnimeList', group: 'Sumber'),
  hours(SettingsPage.news, 'Periksa di latar'),
  notify(SettingsPage.news, 'Episode dan chapter baru'),
  prepare(SettingsPage.news, 'Siapkan Beranda lebih dulu'),
  cellular(SettingsPage.news, 'Pakai data seluler'),
  notifyTest(SettingsPage.news, 'Tes notifikasi', group: 'Tidak dapat kabar?'),
  notifyCheck(
    SettingsPage.news,
    'Cek episode baru',
    group: 'Tidak dapat kabar?',
  );

  const SettingId(this.page, this.title, {this.group, this.under});

  final SettingsPage page;
  final String title;
  final String? group;
  final SettingId? under;
}
