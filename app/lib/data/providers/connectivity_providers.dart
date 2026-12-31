import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/connectivity.dart';
import '../../platform/device_kind.dart';
import 'gateway_providers.dart';

final connectivityProvider = Provider<Connectivity>(
  (ref) => deviceConnectivity(),
);

final platformOnlineProvider = StreamProvider<bool>(
  (ref) => ref.watch(connectivityProvider).watch(),
);

class OfflineMode extends Notifier<bool> {
  @override
  bool build() {
    Future.microtask(_restore);
    return false;
  }

  Future<void> _restore() async {
    try {
      final saved = await ref.read(networkGatewayProvider).state();
      if (ref.mounted) state = saved.offlineMode;
    } on Object {
      return;
    }
  }

  Future<void> set(bool on) async {
    state = on;
    try {
      await ref.read(networkGatewayProvider).setOfflineMode(on);
    } on Object {
      return;
    }
  }
}

final offlineModeProvider = NotifierProvider<OfflineMode, bool>(
  OfflineMode.new,
);

class NetworkTrouble extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(platformOnlineProvider, (_, next) {
      if (next.value == true) state = false;
    });
    return false;
  }

  Future<void> check() async {
    try {
      final now = await ref.read(networkGatewayProvider).state();
      if (ref.mounted) state = now.looksDown;
    } on Object {
      return;
    }
  }

  void clear() => state = false;
}

final networkTroubleProvider = NotifierProvider<NetworkTrouble, bool>(
  NetworkTrouble.new,
);

final offlineProvider = Provider<bool>((ref) {
  if (ref.watch(offlineModeProvider)) return true;
  final online = ref.watch(platformOnlineProvider).value;
  return online == null ? ref.watch(networkTroubleProvider) : !online;
});
