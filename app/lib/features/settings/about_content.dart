const aboutNotes = (
  version: '0.7.1',
  lines: [
    'Pemasangan baru langsung menampilkan Beranda, dan Beranda kini ikut disiapkan server supaya selalu segar.',
    'Setiap episode punya foto adegannya sendiri.',
    'Seek pada torrent lanjut dalam beberapa detik dan tidak mengunduh bagian yang dilewati.',
    'Indeks torrent ketiga dan tracker tambahan supaya rilis lebih cepat menemukan peer.',
    'Subtitle tidak lagi menimpa tombol pemutar, dan APK lebih kecil.',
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
