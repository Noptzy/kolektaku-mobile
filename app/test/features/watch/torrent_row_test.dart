import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/server_choice.dart';
import 'package:kolektaku/features/watch/torrent_offer.dart';
import 'package:kolektaku/features/watch/torrent_row.dart';

import '../../support/fake_torrent_gateway.dart';
import '../../support/screen_harness.dart';

Future<List<ServerChoice>> show(
  WidgetTester tester,
  TorrentChoices offer,
) async {
  final chosen = <ServerChoice>[];
  await ScreenHarness().pump(
    tester,
    SingleChildScrollView(
      child: TorrentOptions(offer: Future.value(offer), onChoice: chosen.add),
    ),
  );
  await tester.pumpAndSettle();
  return chosen;
}

void main() {
  testWidgets('a switched off torrent says where to turn it on', (
    tester,
  ) async {
    await show(tester, const TorrentChoices(enabled: false));
    expect(
      find.text('Torrent mati. Nyalakan di Pengaturan › Aplikasi.'),
      findsOneWidget,
    );
  });

  testWidgets('a search that failed says so instead of an error', (
    tester,
  ) async {
    await show(tester, const TorrentChoices(enabled: true, failed: true));
    expect(find.text('Rilis torrent belum bisa dicari.'), findsOneWidget);
  });

  testWidgets('without playable releases the section says so', (tester) async {
    await show(tester, const TorrentChoices(enabled: true));
    expect(
      find.text('Belum ada rilis torrent yang bisa diputar HP ini.'),
      findsOneWidget,
    );
  });

  testWidgets('on Wi-Fi a release is chosen right away', (tester) async {
    final chosen = await show(
      tester,
      TorrentChoices(enabled: true, choices: [torrentChoice()]),
    );
    expect(find.text('Torrent · 1080p · 1,4 GB · 230 seeder'), findsOneWidget);
    expect(find.text('Terbaik'), findsOneWidget);
    expect(find.byKey(const Key('source-logo-best')), findsOneWidget);
    await tester.tap(find.byKey(const Key('torrent-option-abc')));
    await tester.pumpAndSettle();
    expect((chosen.single as UseTorrent).choice.infoHash, 'abc');
  });

  testWidgets('on mobile data the size is confirmed first', (tester) async {
    final chosen = await show(
      tester,
      TorrentChoices(enabled: true, metered: true, choices: [torrentChoice()]),
    );
    await tester.tap(find.byKey(const Key('torrent-option-abc')));
    await tester.pumpAndSettle();
    expect(find.text('Putar torrent lewat data seluler?'), findsOneWidget);
    expect(chosen, isEmpty);
    await tester.tap(find.text('Putar'));
    await tester.pumpAndSettle();
    expect(chosen, hasLength(1));
  });
}
