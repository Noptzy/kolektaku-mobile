import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/connectivity_providers.dart';
import 'package:kolektaku/data/providers/gateway_providers.dart';

import '../support/fake_network_gateway.dart';

ProviderContainer containerWith(
  FakeNetworkGateway gateway,
  StreamController<bool> online,
) {
  final container = ProviderContainer(
    overrides: [
      networkGatewayProvider.overrideWithValue(gateway),
      connectivityProvider.overrideWithValue(FakeConnectivity(online.stream)),
    ],
  );
  addTearDown(container.dispose);
  addTearDown(online.close);
  container.listen(offlineProvider, (_, _) {});
  return container;
}

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('the phone losing its validated internet means offline', () async {
    final online = StreamController<bool>();
    final container = containerWith(FakeNetworkGateway(), online);
    await settle();
    expect(container.read(offlineProvider), isFalse);
    online.add(false);
    await settle();
    expect(container.read(offlineProvider), isTrue);
    online.add(true);
    await settle();
    expect(container.read(offlineProvider), isFalse);
  });

  test('the saved switch is restored and changes reach the core', () async {
    final gateway = FakeNetworkGateway()..offlineMode = true;
    final container = containerWith(gateway, StreamController<bool>());
    await settle();
    expect(container.read(offlineProvider), isTrue);
    await container.read(offlineModeProvider.notifier).set(false);
    expect(gateway.switched, [false]);
    expect(container.read(offlineProvider), isFalse);
  });

  test('failing sites never hide a working connection', () async {
    final gateway = FakeNetworkGateway()..looksDown = true;
    final online = StreamController<bool>();
    final container = containerWith(gateway, online);
    online.add(true);
    await settle();
    await container.read(networkTroubleProvider.notifier).check();
    expect(container.read(networkTroubleProvider), isTrue);
    expect(container.read(offlineProvider), isFalse);
  });

  test(
    'failing requests count only while the core says the net looks down',
    () async {
      final gateway = FakeNetworkGateway()..looksDown = true;
      final online = StreamController<bool>();
      final container = containerWith(gateway, online);
      await container.read(networkTroubleProvider.notifier).check();
      expect(container.read(offlineProvider), isTrue);
      online.add(true);
      await settle();
      expect(container.read(offlineProvider), isFalse);
      gateway.looksDown = false;
      await container.read(networkTroubleProvider.notifier).check();
      expect(container.read(networkTroubleProvider), isFalse);
    },
  );
}
