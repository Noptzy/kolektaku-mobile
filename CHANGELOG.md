# Catatan perubahan

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/) dan versi mengikuti [SemVer](https://semver.org/lang/id/).

## [0.8.4] — 2026-12-30

Film dan series tidak lagi macet saat dilanjutkan, subtitle Indonesia tidak lagi hilang diam-diam, dan daftar episode sama lengkapnya di halaman detail maupun saat menonton.

### Ditambahkan
- Rating per episode untuk anime dan series. Rating yang baru dinilai segelintir orang tidak ditampilkan. Anime juga menampilkan durasi, tanggal tayang, dan sinopsis tiap episode bila datanya ada.
- Pilihan musim berupa deretan kartu berposter di halaman detail dan halaman tonton, jadi bisa melihat dan memutar musim lain tanpa keluar. Anime menampilkan musim sebelum dan sesudahnya.

### Diubah
- Daftar episode di halaman tonton memakai kartu yang sama dengan halaman detail.
- Rentang episode (1-50, 51-100, dan seterusnya) menjadi satu baris yang digeser ke samping, dan yang aktif otomatis ke tengah.
- Saat memuat, kucing Kolektaku muncul di tengah pemutar menggantikan tulisan "Memuat…".
- Pilihan yang aktif sekarang terisi penuh seperti tombol, dan penandanya meluncur melar dari pilihan lama ke pilihan baru di semua tab, chip, dan navigasi bawah.

### Diperbaiki
- Subtitle yang gagal dimuat terus dicoba lagi sampai muncul. Bila berkas Indonesianya tetap gagal, dipakai terjemahan dari Inggris.
- Terjemahan yang gagal tidak lagi menghapus subtitle yang sudah tampil, dan dicoba lagi sendiri.
- Film dan series yang dilanjutkan dari menit terakhir tidak lagi macet di "Memuat…" lalu mengulang terus, padahal videonya sudah berputar.
- Pemberitahuan "Sumber belum merespons" tidak lagi bertumpuk dengan tanda memuat.
- Posisi yang digeser saat video dijeda langsung tersimpan, jadi "Lanjut" kembali ke tempat yang benar.
- Episode anime dari sumber cepat mulai dari posisi yang tersimpan di aplikasi, bukan dari posisi lama yang diingat sumbernya.

## [0.8.3] — 2026-12-29

Anime mulai lebih cepat, film dan series lebih tahan gagal, dan Koleksi menampilkan semuanya jadi satu.

### Ditambahkan
- Sumber cepat untuk anime, dipakai lebih dulu secara otomatis. Tombol Tonton langsung aktif tanpa menunggu pencocokan sumber, dan aplikasi pindah ke sumber lain bila sumber ini bermasalah. Sumber yang kamu pilih sendiri tetap dihormati.
- Sumber cadangan untuk film dan series yang tidak ada di sumber utama, dengan pilihan resolusi dan subtitle.
- Tab Pemeran, Info, dan Terkait di halaman film dan series, serta sinopsis, durasi, tanggal tayang, dan jadwal episode berikutnya.
- Film dan series di Riwayat, Lanjutkan, dan Top 10 Beranda.
- Pilihan jenis utama di Beranda: anime, komik, novel, atau film.
- Filter di Koleksi menurut bagian, status riwayat, dan urutan.

### Diubah
- Koleksi menampilkan semua jenis jadi satu, lalu bisa disaring per jenis.
- Halaman Cari punya pilihan Semua, Anime, Film & series, Komik, dan Novel, dengan saran campuran di Semua.
- Judul film dalam aksara lain ditampilkan dengan nama Inggrisnya.

### Diperbaiki
- Film dan series terus dicoba ulang saat sumbernya belum merespons, lalu lanjut dari menit terakhir begitu internet kembali.
- Pemberitahuan di pemutar tidak lagi menimpa judul.

### Catatan
- Film belum bisa diunduh atau dijadikan favorit.

## [0.8.2] — 2026-12-29

Film dan series memakai pemutar Kolektaku, dan bisa dicari dari halaman Cari.

### Ditambahkan
- Hasil film dan series di halaman Cari, dengan kunci TMDB terisi.
- Resolusi film dari 480p sampai 4K, sesuai yang tersedia di tiap judul.
- Kecepatan putar film dari pengaturan pemutar.
- Tampilan subtitle (ukuran, warna, tepi, latar) langsung dari pemutar, untuk semua video.
- Waktu subtitle bisa dimajukan atau dimundurkan, untuk semua video.

### Diperbaiki
- Tombol dan menu bawaan sumber film tidak lagi bertumpuk atau terpotong di mode berdiri.
- Subtitle Indonesia yang ternyata berhenti di tengah video diganti otomatis dengan terjemahan dari Inggris.
- Tombol pemutar kembali hilang sendiri setelah video yang lama dimuat mulai berjalan, jadi subtitle tidak tertahan di mode berdiri.

## [0.8.1] — 2026-12-29

Film dan series sekarang bisa dicari dan ditonton di Kolektaku.

### Ditambahkan
- Halaman Film & series, dibuka dari Beranda. Isinya bisa diurutkan menurut yang sedang ramai, populer, skor tertinggi, atau terbaru, dan bisa dicari menurut judul. Daftarnya memakai kunci TMDB dari halaman Data judul.
- Halaman detail film dan series dengan sinopsis, trailer, serta pilihan musim dan episode.
- Film diputar langsung di aplikasi dengan tombol bawaan sumbernya, termasuk kecepatan, kualitas, dan layar penuh. Posisi terakhir disimpan dan muncul di rel Lanjut nonton.
- Subtitle film berbahasa Inggris diterjemahkan otomatis bila subtitle Indonesia belum ada.

### Catatan
- Film belum bisa diunduh atau dijadikan favorit.
- Tidak semua judul di daftar punya video yang bisa diputar.

## [0.8.0] — 2026-12-29

Data anime lebih lengkap dari TMDB dan MyAnimeList, memakai kunci milikmu sendiri.

### Ditambahkan
- Halaman Data judul di Pengaturan untuk mengisi kunci TMDB dan MyAnimeList. Kunci diperiksa sebelum disimpan, hanya ada di HP, dan bisa dicabut kapan saja.
- Dengan kunci TMDB: thumbnail dan judul episode dari TMDB, sinopsis bahasa Indonesia bila tersedia, trailer dan banner yang belum ada, serta daftar layanan resmi di Indonesia dari JustWatch.
- Dengan kunci MyAnimeList: sinopsis, dan skor, durasi, tanggal, serta studio yang masih kosong.
- Logo dan atribusi TMDB di halaman Tentang.

### Diubah
- Thumbnail dan judul episode memakai TMDB lebih dulu bila kuncinya diisi. Episode yang kosong diisi dari sumber sebelumnya. Tanpa kunci, aplikasi berjalan seperti versi 0.7.1.
- Halaman detail yang tersimpan di HP dihapus setelah 150 hari.

## [0.7.1] — 2026-12-15

Beranda langsung tampil di pemasangan baru, foto per episode, indeks torrent ketiga, dan seek torrent yang cepat.

### Ditambahkan
- Beranda ikut dibawa di dalam aplikasi, jadi pemasangan baru langsung menampilkan hero, Top 10, dan Episode baru, lalu disegarkan di latar.
- Beranda yang disiapkan server dan diperbarui otomatis tiap 20 menit. Aplikasi mengambilnya paling sering tiap 5 menit dan hanya memakai bagian yang lebih baru dari miliknya.
- Foto adegan untuk setiap episode di halaman detail dan daftar episode, tidak lagi gambar judul yang berulang.
- Indeks torrent ketiga yang dicari lewat ID Kitsu. Hasilnya sudah menunjuk file episode, ukuran, seeder, dan tracker-nya sendiri.

### Diubah
- Magnet torrent kini memakai tiga tracker publik tambahan supaya peer lebih cepat ditemukan.

### Diperbaiki
- Seek pada torrent ke bagian yang belum terunduh kini lanjut dalam beberapa detik. Unduhan yang jauh di depan pemutar hanya diperlambat, tidak dijeda, sehingga koneksi peer tetap hidup.
- Pembaca subtitle torrent ikut melompat saat seek, sehingga bagian yang dilewati tidak ikut diunduh dan kuota tidak terbuang.
- Subtitle tidak lagi menimpa tombol episode sebelumnya, putar, dan berikutnya saat kontrol tampil di layar tegak.
- APK 0.7.0 membawa sisa inti Rust untuk x86_64 tanpa mesin Flutter-nya: unduhan 7 MB lebih besar dan aplikasi gagal dibuka di perangkat x86_64. APK kini hanya berisi ARM.

## [0.7.0] — 2026-12-15

Beranda dan detail jauh lebih cepat, unduhan bisa ditonton di aplikasi tanpa internet, dan torrent hadir sebagai cadangan sampai 4K.

### Ditambahkan
- Torrent sebagai cadangan di Ganti server, sampai 4K. Rilis dari indeks rilis terbaik dan indeks umum tampil dengan logo, resolusi, ukuran, dan jumlah seeder. Hanya rilis yang bisa diputar HP ini yang ditampilkan, dan rilis dari musim lain disaring. Torrent tidak pernah dipilih otomatis.
- HP tidak pernah mengunggah saat memutar torrent. Unduhan berhenti sendiri bila sudah jauh di depan pemutar, cache dipangkas sesuai batas, dan torrent berhenti begitu pemutar ditutup atau server diganti.
- Subtitle di dalam file torrent tampil bertahap selama video berjalan, dan ikut diterjemahkan.
- Pengaturan › Torrent: sakelar (mati bawaan) dengan penjelasan sekali, dan batas cache 1, 2, atau 4 GB. Memakai data seluler selalu ditanya dulu beserta ukurannya.
- Unduhan bisa diputar langsung di pemutar aplikasi, lengkap dengan subtitle terjemahan dan teks asli. Pilih yang tampil duluan di Pengaturan. Subtitle unduhan sebelum 0.7.0 dibaca sekali dari filenya.
- Mode offline: aplikasi tahu saat HP tidak terhubung, dan bisa dinyalakan manual di Pengaturan › Data. Beranda berganti menjadi Tontonan offline; kartu yang butuh internet diredupkan.
- Logo tiap sumber tampil di tempat namanya muncul.
- Situs yang diblokir DNS penyedia internet dijangkau lewat DNS over HTTPS.
- Satu tugas latar menyiapkan Beranda dan detail yang mungkin dibuka, sekaligus memeriksa judul yang diikuti.

### Diubah
- Beranda langsung tampil dari simpanan terakhir lalu disegarkan per bagian. "Episode baru" tidak lagi menunggu situs yang paling lambat.
- Detail tampil dari simpanan dulu; episode baru diperiksa sesudahnya tanpa menunggu judul episode.
- Halaman Tonton: tombol episode sebelumnya dan berikutnya pindah ke dalam pemutar di samping tombol putar. Sumber dan server kini satu tombol di samping Unduh.
- Ganti server tetap bisa dibuka saat server biasa masih memuat atau gagal semua, jadi torrent dan sumber lain selalu terjangkau.

### Diperbaiki
- Beranda dan detail di Android bisa butuh beberapa menit karena setiap paket jaringan dicatat ke log sistem. Kini Beranda tampil dalam hitungan detik.
- Sheet bawah (misalnya Filter) tidak lagi tertutup dock.
- Unduhan dari sumber yang menyatukan suara di dalam stream video kini tetap bersuara.
- Sampul judul di Tontonan offline dan riwayat setelah menonton unduhan kini selalu terbaru.
- Daftar episode di layar penuh landscape kini mengisi panelnya, tanpa kotak kosong di bawah.

## [0.6.0] — 2026-11-22

Redesain tampilan. Tidak ada perubahan di inti Rust.

### Ditambahkan
- Dock navigasi melayang berbentuk pil berbahan kaca dengan indikator yang bergeser dan ikon yang bereaksi saat dipilih. Bila HP terasa berat, kaca otomatis turun menjadi permukaan solid sampai aplikasi dibuka lagi.
- Kartu "Lanjutkan" yang lebih informatif: jenis (Anime, Komik, atau Novel), waktu terakhir, sisa waktu atau halaman, bilah progres, dan tombol putar.
- Sambutan lima halaman saat pemasangan baru dengan dinding poster, tombol Lewati, dan hanya tampil sekali. Bisa dilihat lagi dari Pengaturan > Tentang.
- Toast "Urungkan" di Koleksi melayang di atas dock, bisa digeser ke bawah atau ke samping untuk ditutup, dan penghitung waktunya berhenti selagi disentuh.
- Getar ringan saat riwayat digeser melewati ambang hapus, dan saat terhapus.
- Pemuat bergambar garis tipis untuk tunggu tanpa bentuk: persiapan stream, pencarian dari gambar, dan daftar genre.
- Top 10 kini satu rail berjudul "Top 10 hari ini" dengan sakelar Anime dan Komik, angka peringkat solid, dan peringkat 1 berwarna aksen. Judul dan skor tampil di bawah tiap poster.
- Mengetuk tab Beranda saat sudah di Beranda menggulir ke atas.
- Gerbang rilis kini memeriksa bahwa bunyi notifikasi "tuturu" ada di APK.

### Diubah
- Skor di kartu kini berupa bintang emas di baris info, bukan lencana di pojok poster.
- Tombol Simpan dan Trailer di hero kini tombol ikon.
- Rail episode dan chapter baru memakai chip "Ep N" dari label terbaru, bukan lencana "Baru" (lencana tetap dipakai bila labelnya tidak ada).
- Anime musim ini tidak lagi mengulang judul yang sudah tampil di hero, Top 10, atau Episode baru.
- Filter jenis di rail Lanjutkan Beranda dihapus (pengalih jenis tetap ada di Koleksi).
- Pengaturan dikelompokkan ulang menjadi Tampilan dan isi, Menonton dan membaca, dan Sistem.
- Tombol filter pencarian kini berbingkai dengan lencana jumlah filter aktif; seksi filter yang pendek tampil sebagai daftar bercentang.
- Sheet "Lanjutkan menonton?" menampilkan thumbnail, judul, dan menit terakhir.
- Pembaca komik memberi tahu "Melanjutkan dari halaman N", dan halaman yang belum dimuat tampil sebagai kerangka seukuran halaman.

### Diperbaiki
- Beranda yang semua rail-nya kosong kini menampilkan pesan dan tombol coba lagi, tidak lagi layar kosong.
- Penghitung slide unggulan tidak lagi menampilkan "01 / 01" untuk satu slide.

## [0.5.0] — 2026-11-20

### Ditambahkan
- Unduh episode anime: satu episode dari halaman Tonton, atau beberapa sekaligus/semua dari halaman detail (pilih episode). Video HLS diunduh paralel, subtitle diterjemahkan saat diunduh, lalu disatukan menjadi satu file MKV (video, suara, subtitle terjemahan + subtitle asli yang bisa dipilih) di Movies/Kolektaku. Sumber yang memberi file MP4 langsung disimpan apa adanya.
- Tombol bulat di kanan bawah (di atas navbar) selama ada unduhan, dengan cincin progres di tepinya dan panah beranimasi; diketuk membuka halaman Unduhan (batal, coba lagi, putar, hapus).
- Pengaturan › Unduhan: kualitas unduhan dan pilihan subtitle (terjemahan + asli, asli saja, tanpa subtitle). Unduhan tetap berjalan di latar dengan notifikasi progres.
- Riwayat di Koleksi berupa daftar dengan kotak cari, area gulir sendiri (sekitar 5 baris terlihat), waktu tonton sejajar dengan nomor episode, dan geser kiri/kanan untuk menghapus satu riwayat (bisa diurungkan).

### Diperbaiki
- Sumber anime ke-3 tidak muncul untuk judul yang sudah pernah dibuka sebelum sumber itu ditambahkan (tautan lama yang masih segar dipakai tanpa mencari di sumber baru). Kini sumber yang belum punya tautan ikut dicari, dan sumber yang memang tidak punya judulnya tidak dicari ulang setiap kali dibuka.
- Subtitle yang dipilih sendiri di pemutar (misalnya Inggris) tidak lagi diam-diam diterjemahkan ke Indonesia begitu terjemahannya selesai; terjemahan tetap bisa diminta lewat tombol "Terjemahkan ke …".

## [0.4.1] — 2026-11-16

### Ditambahkan
- Pemutar ala YouTube: ketuk dua kali di sisi kiri atau kanan melompat 10 detik, ketukan berikutnya menambah (+20, +30 detik) dengan penanda di layar; ketuk dua kali di tengah memutar atau menjeda; tahan di layar memutar 2x selama ditahan; tombol putar atau jeda besar di tengah.
- Geser bilah posisi memperlihatkan gelembung waktu tujuan beserta selisihnya (misalnya 12:34 +0:45), dan kontrol tidak lagi hilang saat bilah sedang digeser.
- Pencarian dari gambar: tombol "Coba dengan contoh" yang mencari satu frame bawaan, untuk melihat hasilnya tanpa memilih gambar.
- Pengaturan > Notifikasi: tombol "Periksa sekarang" yang langsung memeriksa favoritmu dan mengirim notifikasi bila ada episode atau chapter baru.
- Sumber anime ke-3 sebagai cadangan bila salah satu sumber sedang mati: daftar episode, sub dan dub, beberapa server, subtitle, serta tombol lewati intro dan outro.
- Pengaturan → Kelola sumber: tombol "Cek koneksi semua sumber" yang menunjukkan tiap sumber aktif (dengan waktu jawabnya), berubah tampilannya, atau tidak bisa dijangkau.

### Diubah
- Kartu "Sumber sedang tidak bisa dijangkau" di Beranda dihapus; sumber yang mati cukup dilewati tanpa mengganggu.
- "Coba notifikasi" kini meminta izin lebih dulu bila belum diberikan dan menjelaskan bila gagal, tidak lagi mati diam-diam. File bunyi "tuturu" dijaga agar tidak ikut terbuang saat paket dikecilkan.

### Diperbaiki
- Memperbesar halaman komik dengan dua jari kini berpusat di antara jari, tidak lagi selalu bergeser ke pojok kiri bawah.
- Judul bersubjudul (misalnya film Kimetsu no Yaiba: Mugen Jou-hen) kini ikut dicari lewat bagian khasnya, sehingga ketemu di sumber yang tidak menjawab judul panjang.

## [0.4.0] — 2026-11-16

### Ditambahkan
- Notifikasi episode dan chapter baru untuk judul favorit (bunyi "tuturu"), serta notifikasi saat ada versi baru Kolektaku. Diatur di Pengaturan > Notifikasi; izin diminta saat pertama kali memfavoritkan.
- Gulir tersambung di pembaca komik dan novel: chapter berikutnya muncul di bawah dengan pembatas, bisa dimatikan di Pengaturan > Pembaca.
- Gambar di dalam chapter novel (termasuk yang dimuat belakangan) tampil dan bisa diketuk untuk diperbesar.
- Sorotan novel: tahan kata atau kalimat di pembaca novel lalu pilih Sorot; tersimpan di Koleksi → Novel dan membuka paragrafnya lagi bila diketuk.
- Sumber novel cadangan berbahasa Inggris untuk judul yang tidak ada di dua sumber utama (misalnya Hyouka).
- Pilihan suara (dub) di lembar server, dikelompokkan di bawah sumbernya.
- Tombol "Mungkin ini?" bila sumber belum yakin judul yang cocok, dan "Belum tayang" untuk judul yang belum rilis.
- Peringatan "Video ini mungkin bukan filmnya" bila durasi video jauh di bawah durasi film.

### Diubah
- Pencocokan judul ke sumber diperketat: nomor katalog (AniList dan MAL) dipakai lebih dulu; format, tahun, dan status yang beda menolak kecocokan; kembaran dub tidak lagi menimpa entri aslinya. Memperbaiki film belum tayang yang memutar film lain dan kartu ganda "Data terbatas".
- Daftar chapter novel yang dikelompokkan situs kini terbaca, dan judul novel yang hanya beda spasi atau ejaan kini cocok.
- Hasil cari Komik dan Novel tampil ke bawah (bukan menyamping), keadaan kosong tidak terpotong, subtitle naik di atas kontrol pemutar.
- Data (favorit, riwayat, tautan, cache) disimpan dalam satu basis data SQLite; data lama dipindahkan otomatis dan berkasnya disimpan dengan akhiran `.migrated`.
- Pencarian tidak lagi menunggu situs yang lambat lebih dari 4 detik; halaman situs yang pernah dibuka disimpan 15 menit.
- Ukuran paket turun dari 59,4 MB ke sekitar 25 MB (pustaka terkompresi, profil rilis Rust, paket tak terpakai dilepas).
- Pencarian dari gambar tidak lagi membuka kamera otomatis; harus ditekan dulu.

## [0.3.1] — 2026-11-16

### Diperbaiki
- Pembaruan dari versi 0.2.x gagal terpasang dengan pesan "paket tampaknya tidak valid". Penyebabnya nomor build internal 0.3.0 lebih rendah daripada build 0.2.x per-ABI yang terpasang, sehingga Android menolaknya sebagai penurunan versi. Nomor build kini dimulai dari 5001 dan dijaga oleh tes agar selalu di atas semua build lama.
- Rilis 0.3.0 dicabut karena tidak bisa dipasang di atas versi lama; 0.3.1 memuat semua isinya.

## [0.3.0] — 2026-11-16

### Ditambahkan
- Terjemahan otomatis: subtitle bahasa asing, sinopsis, dan teks novel diterjemahkan ke bahasa pilihan (Indonesia dari awal), dengan teks asli tampil dulu dan pilihan "Tampilkan teks asli". Bisa dimatikan atau diganti bahasanya di Pengaturan > Terjemahan otomatis; hasilnya disimpan agar tidak diminta dua kali.
- Novel sebagai kategori ketiga: cakupan di Cari, pengalih Anime · Komik · Novel di Koleksi, rel "Novel populer" di Beranda, dan tombol "Baca novelnya" di detail anime dan komik yang berasal dari light novel.
- Pembaca teks untuk novel: paragraf dan ilustrasi, bar yang bisa disembunyikan, daftar chapter, lembar Tampilan baca (lima ukuran huruf, tiga jarak baris), progres tersimpan per paragraf, dan chapter berikutnya disiapkan lebih dulu.
- Dua sumber novel (Indonesia dan Inggris) dengan pencocokan ketat yang menolak judul fanfiksi, light novel didahulukan daripada web novel.
- Sumber komik ketiga berbahasa Inggris untuk judul yang tidak ada di Komiku dan KomikIndo (misalnya Medalist, Monster, dan Tower of God); dicocokkan lewat nomor katalog yang tercantum di halamannya.
- Warna aksen aplikasi bisa dipilih di Pengaturan > Tampilan, dengan pratinjau langsung.
- Logo asli situs dan jejaring sosial pada tautan di halaman detail.

### Diubah
- Rilis berupa satu berkas `kolektaku-mobile-<versi>.apk` untuk ponsel ARM 64-bit dan 32-bit; varian per ABI dan varian emulator tidak lagi dibagikan.
- Pencarian komik juga mencoba judul tanpa tanda kurung, titik dua, dan tanda seru, sehingga judul seperti "[Oshi no Ko]" kini ketemu di kedua sumber komik.
- Halaman "tidak ada hasil" Komiku dibaca sebagai daftar kosong, bukan sebagai situs yang berubah.
- Novel tidak lagi muncul di daftar Komik. Favorit dan riwayat Komik yang ternyata novel dipindahkan otomatis ke Novel saat aplikasi dibuka dengan internet; berkas lama dicadangkan lebih dulu.

## [0.2.2] — 2026-11-15

### Diubah
- Hero Beranda didesain ulang ala billboard: kartu poster bersudut bulat dengan sampul tajam, gradasi gelap di bawah, teks dan tombol di atas gambar, dan penghitung di pojok kartu. Lapisan blur dihapus karena menimbulkan garis di sebagian ponsel.
- Riwayat di Koleksi memakai kartu poster yang sama dengan Favorit dan ikut menggulir halaman, tidak lagi dalam kotak sendiri.
- Pengaturan pemutar: Resolusi, Subtitle, Suara, dan Kecepatan membuka daftar pilihannya di sheet yang sama dengan tombol kembali; teks lebih kecil dan selalu satu baris. Tombol kembali sistem kembali ke menu dulu sebelum menutup sheet.
- Halaman Tentang memuat catatan versi terpasang dan sumber data.

### Dihapus
- Kotak riwayat yang menggulir sendiri, serta keterangan persen tonton dan "x jam lalu" di baris riwayat.

## [0.2.1] — 2026-11-14

### Ditambahkan
- Pembaruan otomatis: aplikasi mengecek rilis baru setiap dibuka (tanpa batas 12 jam), mengunduhnya sendiri, dan menampilkan sheet untuk memasangnya; "Cek pembaruan" di Pengaturan tetap bisa dipakai kapan saja dan status "sudah terbaru" menyebut versi terpasang.
- Status "sudah versi terbaru" di Pengaturan menyebut versi yang terpasang.

### Diubah
- Pengecekan pembaruan saat dibuka tidak lagi dibatasi 12 jam.

## [0.2.0] — 2026-11-14

### Ditambahkan
- Hero Beranda berkategori dan berputar otomatis: rating tertinggi minggu ini, terbaru, baru saja tamat, baru saja comeback, dan sedang ramai; tiap slide punya sinopsis singkat dan sampul yang tajam.
- Tombol pengaturan di pemutar: resolusi, subtitle, suara (sub atau dub), dan kecepatan dalam satu tempat.
- Pertanyaan "Lanjut dari menit sekian atau mulai dari awal" saat episode punya progres.
- Zoom cubit di pembaca komik.
- Semua sheet bawah bisa ditutup dengan menggeser ke bawah.
- Koleksi: pengalih Anime/Komik penuh lebar, riwayat dalam kotak sendiri yang bisa digulir, dan riwayat langsung membuka episode atau chapter itu. Data Koleksi disegarkan setiap tab dibuka.
- Filter Anime/Komik di baris Lanjutkan pada Beranda.
- Cache: gambar disimpan di perangkat, jawaban katalog disimpan beberapa menit (juga dipakai saat offline), dan detail, daftar episode, serta tautan video diingat di memori sehingga kembali ke layar yang sama tidak memuat ulang.

### Diubah
- Istilah "manga" di layar menjadi "komik"; satuan komik ditulis "chapter".
- Skeleton kartu menggantikan spinner saat hasil pencarian dimuat.
- Pencarian sumber ikut memakai judul sinonim, jadi lebih banyak komik dan anime yang ditemukan.
- Pesan "Chapter tidak ditemukan" atau "Episode tidak ditemukan" menggantikan pesan error umum.

### Diperbaiki
- Ikon pengaturan di Koleksi berpindah ke tab Pengaturan, tidak lagi menumpuk halaman di dalam Koleksi.
- Skeleton halaman detail, pratinjau subtitle, dan deretan titik warna subtitle tampil benar.

## [0.1.0] — 2026-11-14

Penulisan ulang total: antarmuka Flutter dengan inti Rust.

### Ditambahkan
- Beranda gabungan anime dan manga, dengan porsi yang mengikuti pilihan "Lebih suka" di Pengaturan.
- Pencarian universal: anime, manga, karakter, staf (pengisi suara, penulis, sutradara), dan studio. Nama studio yang diketik di pencarian anime otomatis tampil terpisah di atas hasil.
- Filter pencarian: genre, format, status tayang/terbit, sumber cerita, urutan, dan tahun, termasuk menjelajah hanya dengan filter.
- Halaman profil karakter, staf, dan studio dengan biodata dan tautan sosial.
- Info di halaman detail yang bisa diklik: studio, format, status, sumber cerita, dan genre membuka pencarian atau profil terkait.
- Pencarian dari gambar (kamera atau berbagi gambar).
- Dua sumber video anime dengan penjelasan perbedaannya; sumber utama bisa dipilih di Pengaturan, dan aplikasi otomatis beralih bila sumber gagal.
- Pemutar: kualitas, kecepatan, lewati intro dan outro (penanda di bar geser), pilihan server Sub/Dub dengan bahasa audio, subtitle dengan pratinjau (ukuran, warna, tepi, latar), layar tetap menyala saat memutar, dan PiP.
- Pembaca manga, tautan silang anime dan manga, serta Koleksiku (lanjutkan, favorit, riwayat).
- Pengaturan berbentuk daftar dengan sub-halaman dan penjelasan.
- Pembaruan sendiri: cek otomatis paling sering 12 jam sekali, cek manual, catatan rilis, unduhan dengan progres dan verifikasi SHA-256.

### Diubah
- Skeleton pemuatan lebih terlihat; judul episode dimuat paralel dengan pencocokan sumber sehingga detail terbuka lebih cepat.
- Sheet dan modal memakai sudut membulat dengan garis tepi.

### Diperbaiki
- Entri ganda dari satu sumber (rilis yang sama terdaftar dua kali) tidak lagi ditawarkan dua kali.
- Server "Dub" yang sebenarnya menunjuk ke video Sub tidak lagi ditawarkan.
