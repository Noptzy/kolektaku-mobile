const aboutNotes = (
  version: '0.8.3',
  lines: [
    'Anime memakai sumber cepat sebagai pilihan pertama, jadi episode mulai jauh lebih cepat.',
    'Film dan series terus dicoba ulang dan punya sumber cadangan.',
    'Koleksi menampilkan semua jenis jadi satu, lengkap dengan filter.',
    'Halaman film dan series punya pemeran, info, judul terkait, dan sinopsis tiap episode.',
  ],
);

const aboutLines = [
  'Katalog, skor, dan data karakter dari AniList.',
  'Judul episode dan sinopsis dari MyAnimeList.',
  'Thumbnail episode, judul episode, dan sinopsis Indonesia dari TMDB bila '
      'kuncinya diisi.',
  'Daftar film dan series dari TMDB.',
  'Pencarian dari gambar oleh trace.moe.',
  'Video, komik, dan novel diambil dari situs pihak ketiga yang bisa '
      'dimatikan di Kelola sumber.',
  'Terjemahan otomatis memakai layanan terjemahan daring.',
  'Pembaruan aplikasi diambil dari halaman Releases di GitHub.',
];

List<String> notesFor(String? installed) =>
    installed == aboutNotes.version ? aboutNotes.lines : const [];
