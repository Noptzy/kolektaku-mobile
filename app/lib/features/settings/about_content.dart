const aboutNotes = (
  version: '0.8.0',
  lines: [
    'Halaman baru Data judul di Pengaturan untuk mengisi kunci TMDB dan MyAnimeList milikmu sendiri.',
    'Dengan kunci TMDB, thumbnail dan judul episode diambil dari TMDB, sinopsis tampil dalam bahasa Indonesia bila tersedia, dan layanan resmi di Indonesia ikut ditampilkan.',
    'Dengan kunci MyAnimeList, sinopsis dan data anime yang kosong ikut dilengkapi.',
    'Tanpa kunci, aplikasi tetap berjalan seperti biasa.',
  ],
);

const aboutLines = [
  'Katalog, skor, dan data karakter dari AniList.',
  'Judul episode dan sinopsis dari MyAnimeList.',
  'Thumbnail episode, judul episode, dan sinopsis Indonesia dari TMDB bila '
      'kuncinya diisi.',
  'Pencarian dari gambar oleh trace.moe.',
  'Video, komik, dan novel diambil dari situs pihak ketiga yang bisa '
      'dimatikan di Kelola sumber.',
  'Terjemahan otomatis memakai layanan terjemahan daring.',
  'Pembaruan aplikasi diambil dari halaman Releases di GitHub.',
];

List<String> notesFor(String? installed) =>
    installed == aboutNotes.version ? aboutNotes.lines : const [];
