const aboutNotes = (
  version: '0.8.2',
  lines: [
    'Film dan series sekarang memakai pemutar Kolektaku penuh, jadi tombolnya tidak lagi bertabrakan.',
    'Subtitle Indonesia yang berhenti di tengah video diganti otomatis dengan terjemahan dari Inggris.',
    'Film dan series ikut muncul di halaman Cari.',
    'Resolusi film, tampilan subtitle, dan waktu subtitle bisa diatur langsung dari pemutar.',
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
