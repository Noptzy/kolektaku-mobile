import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/torrent_section.dart';
import 'package:kolektaku/src/rust/dto/torrent.dart';

import '../../support/fake_torrent_gateway.dart';
import '../../support/screen_harness.dart';

Future<FakeTorrentGateway> open(
  WidgetTester tester, {
  bool enabled = false,
}) async {
  final harness = ScreenHarness();
  harness.torrent.stored = TorrentSettingsDto(enabled: enabled, cacheMb: 2048);
  await harness.pump(
    tester,
    const SingleChildScrollView(child: TorrentSection()),
  );
  return harness.torrent;
}

void main() {
  test('the summary says off or the cache size', () {
    expect(torrentSummary(null), 'Mati');
    expect(
      torrentSummary(const TorrentSettingsDto(enabled: true, cacheMb: 4096)),
      'Nyala · cache 4 GB',
    );
  });

  testWidgets('switching torrent on explains the cost once and then saves', (
    tester,
  ) async {
    final gateway = await open(tester);
    await tester.tap(find.byKey(const Key('torrent-switch')));
    await tester.pumpAndSettle();
    expect(find.text('Nyalakan torrent?'), findsOneWidget);
    await tester.tap(find.text('Nyalakan'));
    await tester.pumpAndSettle();
    expect(gateway.saved.single.enabled, isTrue);
  });

  testWidgets('declining keeps it off and the cache limit can change', (
    tester,
  ) async {
    final gateway = await open(tester);
    await tester.tap(find.byKey(const Key('torrent-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(gateway.saved, isEmpty);
    await tester.tap(find.text('4 GB'));
    await tester.pumpAndSettle();
    expect(gateway.saved.single.cacheMb, 4096);
  });
}
