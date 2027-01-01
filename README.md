<p align="center">
  <img src="media/kolektaku-logo.png" alt="Logo Kolektaku" width="140">
</p>

<h1 align="center">Kolektaku</h1>

<p align="center">
  Nonton anime, film, dan series, baca komik dan novel, dalam satu aplikasi.<br>
  Untuk Android dan Windows.
</p>

<p align="center">
  <a href="https://github.com/Noptzy/kolektaku-mobile/releases/latest"><b>Unduh versi terbaru</b></a> ·
  <a href="CHANGELOG.md">Catatan perubahan</a>
</p>

<p align="center">
  <img src="media/screenshots/windows-beranda.webp" alt="Beranda Kolektaku di Windows" width="820">
</p>

## Yang bisa dilakukan

**Menonton**
- Film dan series sampai 4K kalau sumbernya punya. Video yang macet dibuka ulang sendiri, atau pindah ke sumber lain.
- Subtitle Indonesia, bawaan maupun terjemahan otomatis. Di film dan series, subtitle yang meleset digeser sampai pas dengan suaranya.
- Pilihan suara, kecerahan gambar untuk video HDR, dan pemutar kecil yang tetap jalan saat kamu membuka halaman lain.
- Episode anime bisa diunduh satu, beberapa, atau semuanya menjadi MKV lengkap dengan subtitle, lalu ditonton tanpa internet.

**Membaca**
- Komik digulir, 1 halaman, atau 2 halaman, dari kiri atau dari kanan. Chapter berikutnya tersambung sendiri.
- Novel dengan terjemahan otomatis, pilihan kertas, huruf, dan jarak baris. Kalimat yang kamu sorot tersimpan di Koleksi.

**Mencari dan menyimpan**
- Satu pencarian untuk anime, film, series, komik, novel, karakter, dan studio. Bisa juga dari gambar: kirim potongan adegan anime, Kolektaku mencari judul dan menitnya.
- Jadwal tayang, riwayat, dan kabar saat favoritmu punya episode atau chapter baru.
- Halaman pemeran, pengisi suara, kru, dan studio, lengkap dengan karya mereka.

Warna aplikasi, bahasa terjemahan, dan urutan sumber bisa diatur di Pengaturan.

## Memasang

Buka [rilis terbaru](https://github.com/Noptzy/kolektaku-mobile/releases/latest), lalu unduh satu berkas:

| Perangkat | Berkas | Cara |
|---|---|---|
| Android | `kolektaku.apk` | Buka berkasnya dan izinkan pemasangan dari sumber ini. Berjalan di ponsel 64-bit dan 32-bit. |
| Windows | `kolektaku_windows.exe` | Jalankan. Tidak perlu izin administrator. Windows bisa menampilkan peringatan SmartScreen karena pemasangnya belum ditandatangani. |

**Versi berikutnya datang sendiri.** Kolektaku mengecek rilis baru setiap dibuka, mengunduhnya, dan mencocokkan isinya dengan SHA-256. Kamu tinggal menekan Pasang. Untuk mengecek manual, buka Pengaturan, ketuk baris Kolektaku, lalu Cek versi baru.

Di Windows, pembaruan otomatis dimulai dari 1.0.1. Kalau kamu masih memakai 1.0.0, pasang 1.0.1 manual sekali.

### Kunci TMDB dan MyAnimeList

Aplikasi tetap bisa dipakai tanpa kunci. Dengan kunci gratis milikmu sendiri, film dan series muncul di Beranda, dan data anime jadi lebih lengkap. Panduannya muncul saat aplikasi pertama dibuka, dan bisa dibuka lagi dari Pengaturan.

## Tampilan

<table align="center">
  <tr>
    <td align="center"><img src="media/screenshots/beranda.webp" alt="Beranda" width="240"><br><sub>Beranda</sub></td>
    <td align="center"><img src="media/screenshots/cari.webp" alt="Cari semua jenis judul" width="240"><br><sub>Cari</sub></td>
    <td align="center"><img src="media/screenshots/koleksi.webp" alt="Koleksi dengan riwayat dan simpanan" width="240"><br><sub>Koleksi</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="media/screenshots/detail.webp" alt="Halaman judul" width="240"><br><sub>Halaman judul</sub></td>
    <td align="center"><img src="media/screenshots/episode.webp" alt="Daftar musim dan episode" width="240"><br><sub>Musim dan episode</sub></td>
    <td align="center"><img src="media/screenshots/menonton.webp" alt="Halaman menonton" width="240"><br><sub>Menonton</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="media/screenshots/komik.webp" alt="Pembaca komik" width="240"><br><sub>Membaca komik</sub></td>
    <td align="center"><img src="media/screenshots/novel.webp" alt="Pembaca novel" width="240"><br><sub>Membaca novel</sub></td>
    <td align="center"><img src="media/screenshots/pengaturan.webp" alt="Pengaturan" width="240"><br><sub>Pengaturan</sub></td>
  </tr>
</table>

<p align="center">
  <img src="media/screenshots/windows-judul.webp" alt="Halaman judul di layar lebar" width="760"><br>
  <sub>Halaman judul di Windows</sub>
</p>

## Untuk pengembang

Antarmuka ditulis dengan Flutter, logika dan pengambilan data dengan Rust. Tidak ada server sendiri: semuanya berjalan di perangkatmu, dan isi awal Beranda disiapkan berkala oleh GitHub Actions di repo ini.

| Folder | Isi |
|---|---|
| `app/` | Antarmuka Flutter (Riverpod, go_router, shadcn_ui) dan pemasang Windows |
| `core/` | Workspace Rust: `domain`, `application`, `infrastructure`, `bridge`, `updater` |
| `scripts/` | Verifikasi, pemeriksa, dan skrip rilis |

`domain` tidak bergantung pada apa pun, `application` hanya pada `domain`, dan semua HTTP serta parsing situs ada di `infrastructure`. Folder `app/lib` tidak melakukan HTTP atau parsing situs.

### Memeriksa

```powershell
pwsh scripts/verify.ps1
```

Skrip ini menjalankan `cargo fmt`, `cargo clippy -D warnings`, `cargo test`, `dart format`, `flutter analyze`, `flutter test`, dan pemeriksa rahasia. Pemeriksa tambahan:

```powershell
pwsh scripts/check-lib.ps1          # tidak ada jaringan atau kata Inggris di app/lib
pwsh scripts/check-apk.ps1 -Apk <berkas.apk>   # tidak ada rahasia di APK, daftar host
```

### Membangun

```powershell
cd app
flutter build apk --release --target-platform android-arm,android-arm64
```

Build rilis Android ditandatangani dengan keystore lokal yang diatur lewat `app/android/key.properties` (tidak masuk repo).

Untuk Windows, skrip ini membangun aplikasinya sekaligus merakit pemasangnya. Butuh Visual Studio Build Tools untuk C++.

```powershell
pwsh scripts/build-setup.ps1        # hasilnya dist/kolektaku_windows.exe
```

### Merilis

```powershell
pwsh scripts/release.ps1 -Version 1.0.2              # uji: periksa, bangun, dan siapkan dist/
pwsh scripts/release.ps1 -Version 1.0.2 -Publish     # tag, push, dan buat rilis GitHub
```

Versi di `app/pubspec.yaml` harus sama dengan `-Version`. Hasilnya `kolektaku.apk`, `kolektaku_windows.exe`, dan `latest.json` yang dibaca aplikasi untuk memeriksa pembaruan.

### Menambah sumber

Cukup satu folder di `core/crates/infrastructure/src/sources/`, fixture-nya, dan satu baris di `registry.rs`. `scripts/new-source.ps1` membuat kerangkanya.
