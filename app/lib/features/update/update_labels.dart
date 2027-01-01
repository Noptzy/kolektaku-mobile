import 'update_state.dart';

String megabytes(int bytes) {
  final value = bytes / (1024 * 1024);
  return '${value.toStringAsFixed(1).replaceAll('.', ',')} MB';
}

String percentLabel(double? fraction) =>
    fraction == null ? '' : '${(fraction * 100).round()}%';

String _upToDate(String? installed) {
  if (installed == null || installed.isEmpty) {
    return 'Kolektaku sudah versi terbaru.';
  }
  return 'Kolektaku sudah versi terbaru ($installed).';
}

String updateStatus(UpdateState state) {
  final version = state.offer?.version ?? '';
  return switch (state.phase) {
    UpdatePhase.idle =>
      'Cek apakah ada versi baru. Kolektaku juga mengecek sendiri setiap '
          'dibuka dan mengunduh pembaruan otomatis.',
    UpdatePhase.checking => 'Memeriksa pembaruan…',
    UpdatePhase.upToDate => _upToDate(state.installed),
    UpdatePhase.available => 'Versi $version tersedia.',
    UpdatePhase.downloading => 'Mengunduh versi $version…',
    UpdatePhase.ready => 'Versi $version siap dipasang.',
    UpdatePhase.installing => 'Memasang versi $version…',
    UpdatePhase.failed when state.path != null =>
      'Versi $version belum terpasang. Coba lagi.',
    UpdatePhase.failed =>
      'Pembaruan belum berhasil. Periksa koneksi, lalu coba lagi.',
  };
}
