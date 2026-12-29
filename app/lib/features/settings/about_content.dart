const aboutNotes = (
  version: '0.8.1',
  lines: [
    'Halaman baru Film & series, dibuka dari Beranda. Daftarnya memakai kunci TMDB di Pengaturan > Data judul.',
    'Film dan series diputar langsung di aplikasi dan bisa dilanjutkan dari posisi terakhir.',
    'Subtitle berbahasa Inggris diterjemahkan otomatis bila subtitle Indonesia belum ada.',
    'Film belum bisa diunduh atau dijadikan favorit.',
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
