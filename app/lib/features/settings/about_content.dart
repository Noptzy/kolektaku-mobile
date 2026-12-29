const aboutNotes = (
  version: '0.8.4',
  lines: [
    'Rating, sinopsis, dan pilihan musim juga ada saat menonton, untuk anime dan series.',
    'Film dan series yang dilanjutkan dari menit terakhir tidak lagi macet di "Memuat…".',
    'Subtitle Indonesia yang gagal dimuat terus dicoba lagi sampai muncul.',
    'Pilihan aktif terisi seperti tombol dan meluncur melar saat berpindah tab.',
    'Kucing Kolektaku menemani saat video dimuat.',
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
