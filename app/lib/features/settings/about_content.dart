const aboutNotes = (
  version: '0.7.0',
  lines: [
    'Beranda dan detail tampil dalam hitungan detik, langsung dari simpanan terakhir.',
    'Torrent hadir sebagai cadangan sampai 4K di Ganti server. Nyalakan di Pengaturan › Torrent; HP tidak pernah mengunggah.',
    'Unduhan bisa ditonton di aplikasi lengkap dengan subtitle, juga saat offline lewat Tontonan offline.',
    'Logo tiap sumber tampil, dan situs yang diblokir DNS dijangkau lewat DNS over HTTPS.',
    'Halaman Tonton lebih ringkas: episode sebelumnya dan berikutnya ada di pemutar, sumber dan server satu tombol.',
  ],
);

const aboutLines = [
  'Katalog, skor, dan data karakter dari AniList.',
  'Judul episode dari MyAnimeList.',
  'Pencarian dari gambar oleh trace.moe.',
  'Video, komik, dan novel diambil dari situs pihak ketiga yang bisa '
      'dimatikan di Kelola sumber.',
  'Terjemahan otomatis memakai layanan terjemahan daring.',
  'Pembaruan aplikasi diambil dari halaman Releases di GitHub.',
];

List<String> notesFor(String? installed) =>
    installed == aboutNotes.version ? aboutNotes.lines : const [];
