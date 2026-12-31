import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/gateway_providers.dart';
import '../../data/providers/home_providers.dart';
import '../../data/providers/library_providers.dart';
import '../../data/providers/toast_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/swipe_toast.dart';
import '../films/film_providers.dart';

const eraseDelay = Duration(milliseconds: 600);

class HistoryEraser extends Notifier<bool> {
  Timer? _timer;
  AppLifecycleListener? _leaving;

  @override
  bool build() {
    ref.onDispose(_stop);
    ref.listen(swipeToastProvider, (before, now) {
      if (!state || before == null || before.id == now?.id) return;
      scheduleMicrotask(_erase);
    });
    return false;
  }

  void _stop() {
    _timer?.cancel();
    _leaving?.dispose();
    _timer = null;
    _leaving = null;
  }

  void start() {
    _stop();
    ref
        .read(swipeToastProvider.notifier)
        .show(
          message: 'Riwayat dihapus.',
          actionLabel: 'Urungkan',
          onAction: () async => keep(),
        );
    state = true;
    _timer = Timer(swipeToastDuration + eraseDelay, _erase);
    _leaving = AppLifecycleListener(onHide: _erase);
  }

  void keep() {
    _stop();
    state = false;
  }

  Future<void> _erase() async {
    if (!ref.mounted || !state) return;
    keep();
    final library = ref.read(libraryGatewayProvider);
    for (final kind in MediaKindDto.values) {
      await library.clearHistory(kind);
    }
    await ref.read(filmGatewayProvider).clearHistory();
    if (!ref.mounted) return;
    for (final kind in MediaKindDto.values) {
      ref.invalidate(historyProvider(kind));
      ref.invalidate(continueProvider(kind));
    }
    ref.invalidate(filmHistoryProvider);
    ref.invalidate(waitingFilmsProvider);
  }
}

final historyEraserProvider = NotifierProvider<HistoryEraser, bool>(
  HistoryEraser.new,
);
