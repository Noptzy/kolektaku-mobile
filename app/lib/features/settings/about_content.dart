const aboutNotes = (
  version: '0.8.4',
  lines: [
    'Film dan series yang dilanjutkan dari menit terakhir tidak lagi macet di "Memuat…".',
    'Pemberitahuan coba lagi tidak lagi menimpa tulisan "Memuat…".',
    'Episode anime dari sumber cepat mulai tepat dari posisi yang kamu tinggalkan.',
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
