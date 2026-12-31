import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/menu/menu_item.dart';
import 'package:kolektaku/features/watch/player/video_quality.dart';

const playerMenu = Key('player-menu');

Future<void> openTool(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(Key('tool-$id')));
  await tester.pumpAndSettle();
}

Future<void> openMore(WidgetTester tester) => openTool(tester, 'more');

Future<void> openRow(WidgetTester tester, String id) async {
  await openMore(tester);
  await tester.tap(find.byKey(Key('settings-row-$id')));
  await tester.pumpAndSettle();
}

Future<void> openServers(WidgetTester tester) => openRow(tester, 'server');

bool isChosen(WidgetTester tester, String label) =>
    tester.widget<PlayerMenuItem>(find.byKey(Key('option-$label'))).selected;

Future<void> pick(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(Key('option-$label')));
  await tester.pumpAndSettle();
}

Widget stubPage(VoidCallback close) => const SizedBox.shrink();

Future<void> systemBack(WidgetTester tester) async {
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
        'flutter/navigation',
        const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
        (_) {},
      );
  await tester.pumpAndSettle();
}

const adaptive = [
  VideoQuality(id: 'a', height: 1080, label: '1080p'),
  VideoQuality(id: 'b', height: 720, label: '720p'),
];
