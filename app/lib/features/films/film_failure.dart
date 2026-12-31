import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../platform/device_kind.dart';
import '../../src/rust/error.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/state_view.dart';
import '../settings/settings_pages.dart';

bool needsFilmKey(Object? error) =>
    error is BridgeError && error.kind == BridgeErrorKind.unsupported;

class FilmFailure extends StatelessWidget {
  const FilmFailure({super.key, required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  Future<void> _fillKey(BuildContext context) async {
    await context.push(SettingsPage.catalogKeys.path);
    onRetry();
  }

  @override
  Widget build(BuildContext context) {
    final problem = error;
    if (needsFilmKey(problem)) {
      return StateView.empty(
        key: const Key('film-key-needed'),
        title: 'Isi kunci TMDB dulu',
        message:
            'Daftar film dan series memakai data TMDB. Kuncinya gratis dan '
            'hanya disimpan di $deviceName ini.',
        actionLabel: 'Isi kunci',
        onAction: () => _fillKey(context),
      );
    }
    if (problem is BridgeError) {
      return ErrorStateView(error: problem, onRetry: onRetry);
    }
    return StateView.error(
      title: 'Ada yang tidak beres',
      message: 'Daftar film belum bisa dimuat.',
      actionLabel: 'Coba lagi',
      onAction: onRetry,
    );
  }
}
