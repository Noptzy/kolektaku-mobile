import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/offline/offline_banner.dart';
import 'package:kolektaku/features/offline/offline_home.dart';
import 'package:kolektaku/features/search/search_tab_screen.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/offline.dart';

import '../../support/screen_harness.dart';
import '../downloads/download_support.dart';
import '../home/home_support.dart';

final _png = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0,
  0,
  0,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0,
  0,
  0,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0xF8,
  0xCF,
  0xC0,
  0xF0,
  0x1F,
  0,
  5,
  0,
  1,
  0xFF,
  0x89,
  0x99,
  0x3D,
  0x1D,
  0,
  0,
  0,
  0,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

ScreenHarness offlineHarness() {
  final harness = ScreenHarness();
  harness.network.offlineMode = true;
  harness.downloads.jobs = [
    job(3, DownloadPhaseDto.done, episode: 2, filePath: 'content://media/3'),
    job(4, DownloadPhaseDto.done, episode: 1, filePath: 'content://media/4'),
  ];
  return harness;
}

void main() {
  testWidgets('offline, Home becomes the downloads to watch', (tester) async {
    final harness = offlineHarness();
    harness.offline.titles = {
      'anime:1': OfflineTitleDto(title: 'Judul', cover: _png),
    };
    await openHome(tester, harnessOverride: harness);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('offline-home')), findsOneWidget);
    expect(find.text('Tontonan offline'), findsOneWidget);
    expect(find.text(offlineBannerText), findsOneWidget);
    expect(find.text('2 episode tersimpan'), findsOneWidget);
    expect(find.byKey(const Key('offline-cover-image')), findsOneWidget);
    await tester.tap(find.byKey(const Key('offline-play-4')));
    await tester.pumpAndSettle();
    final request = harness.visits.single.extra! as WatchRequest;
    expect(harness.visits.single.path, Routes.watch);
    expect((request.downloadId, request.episode), (4, 1.0));
  });

  testWidgets('switching offline mode off brings the normal Home back', (
    tester,
  ) async {
    final harness = offlineHarness();
    await openHome(tester, harnessOverride: harness);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('J'), findsOneWidget);
    await tester.tap(find.byKey(const Key('offline-banner-action')));
    await tester.pumpAndSettle();
    expect(harness.network.switched, [false]);
    expect(find.byKey(const Key('offline-home')), findsNothing);
  });

  testWidgets('losing the internet switches Home without a restart', (
    tester,
  ) async {
    final harness = ScreenHarness();
    await openHome(tester, harnessOverride: harness);
    expect(find.byKey(const Key('offline-home')), findsNothing);
    harness.online.add(false);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('offline-home')), findsOneWidget);
    harness.online.add(true);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('offline-home')), findsNothing);
  });

  testWidgets('without downloads the offline Home says how to get some', (
    tester,
  ) async {
    final harness = ScreenHarness()..network.offlineMode = true;
    await harness.pump(tester, const OfflineHome());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('offline-empty')), findsOneWidget);
    expect(find.text('Kembali'), findsNothing);
  });

  testWidgets('without a stored cover the image cache is tried first', (
    tester,
  ) async {
    final harness = ScreenHarness()..network.offlineMode = true;
    harness.downloads.jobs = [
      DownloadDto(
        id: 9,
        target: DownloadTargetDto(
          reference: catalogRef(5),
          kind: MediaKindDto.anime,
          title: 'Sampul',
          episode: 1,
          coverUrl: 'https://img.test/cover.jpg',
        ),
        phase: DownloadPhaseDto.done,
        progress: 1,
        bytes: BigInt.zero,
        filePath: '/f/9.mkv',
        interrupted: false,
        skips: const [],
      ),
    ];
    await harness.pump(tester, const OfflineHome(), settle: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('offline-cover-cached')), findsOneWidget);
  });

  testWidgets('search explains it needs the internet', (tester) async {
    final harness = ScreenHarness()..network.offlineMode = true;
    await harness.pump(tester, const SearchTabScreen(), settle: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('offline-search')), findsOneWidget);
    expect(find.text('Cari butuh internet'), findsOneWidget);
  });
}
