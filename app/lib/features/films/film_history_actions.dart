import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/gateway_providers.dart';
import '../../data/providers/toast_providers.dart';
import '../../src/rust/dto/library.dart';
import 'film_progress.dart';
import 'film_providers.dart';

void refreshFilmHistory(WidgetRef ref) {
  ref.invalidate(filmHistoryProvider);
  ref.invalidate(waitingFilmsProvider);
}

Future<void> removeFilmHistory(WidgetRef ref, ProgressDto progress) async {
  final target = filmTargetIn(progress);
  if (target == null) return;
  final films = ref.read(filmGatewayProvider);
  await films.remove(target);
  refreshFilmHistory(ref);
  ref
      .read(swipeToastProvider.notifier)
      .show(
        message: 'Dihapus dari riwayat.',
        actionLabel: 'Urungkan',
        onAction: () async {
          await films.saveProgress(filmFromProgress(progress, target));
          refreshFilmHistory(ref);
        },
      );
}
