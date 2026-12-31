import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/parts/setting_switch.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';

import '../../support/screen_harness.dart';
import 'settings_support.dart';

Future<ScreenHarness> openSources(
  WidgetTester tester,
  List<SourceStatusDto> sources, {
  SettingId id = SettingId.animeSources,
}) async {
  final harness = await openPage(tester, 'kelola-sumber', sources: sources);
  await openRow(tester, id);
  return harness;
}

bool switched(WidgetTester tester, String id) => tester
    .widget<SwitchFace>(
      find.descendant(
        of: find.byKey(Key('switch-$id')),
        matching: find.byType(SwitchFace),
      ),
    )
    .on;

Future<void> flip(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(Key('switch-$id')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sources are listed by number and never by site name', (
    tester,
  ) async {
    final sources = [
      status('a'),
      status('b'),
      status('m', kind: MediaKindDto.manga),
    ];
    await openSources(tester, sources);
    expect(find.text('Sumber anime'), findsOneWidget);
    expect(find.text('Sumber 1'), findsOneWidget);
    expect(find.text('Sumber 2'), findsOneWidget);
    expect(find.byKey(const Key('switch-m')), findsNothing);
    expect(find.textContaining('Rahasia'), findsNothing);
  });

  testWidgets('each source shows whether it is on, off or skipped', (
    tester,
  ) async {
    await openSources(tester, [
      status('a'),
      status('b', enabled: false),
      status('c', skipped: true),
    ]);
    expect(switched(tester, 'a'), isTrue);
    expect(switched(tester, 'b'), isFalse);
    expect(find.textContaining('Dilewati'), findsOneWidget);
  });

  testWidgets('the switch turns a source off and on again', (tester) async {
    final harness = await openSources(tester, [status('a')]);
    await flip(tester, 'a');
    expect(harness.sources.toggles, ['a|false']);
    expect(switched(tester, 'a'), isFalse);
    await flip(tester, 'a');
    expect(harness.sources.toggles, ['a|false', 'a|true']);
    expect(switched(tester, 'a'), isTrue);
  });

  testWidgets('switching every source of a kind off warns about it', (
    tester,
  ) async {
    await openPage(
      tester,
      'kelola-sumber',
      sources: [
        status('a', enabled: false),
        status('m', kind: MediaKindDto.manga),
      ],
    );
    expect(find.textContaining('tidak ada yang bisa ditonton'), findsOneWidget);
    expect(find.textContaining('tidak ada yang bisa dibaca'), findsNothing);
  });

  testWidgets('the row counts what is on or names the chosen source', (
    tester,
  ) async {
    final harness = await openPage(
      tester,
      'kelola-sumber',
      sources: [status('a'), status('b'), status('c', enabled: false)],
    );
    expect(find.text('2 aktif'), findsOneWidget);
    await openRow(tester, SettingId.animeSources);
    await tester.tap(find.byKey(const Key('main-b')));
    await tester.pumpAndSettle();
    expect(harness.settings.saves.single.animeSource, 'b');
    Navigator.of(tester.element(find.text('Sumber anime'))).pop();
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: settingRow(SettingId.animeSources),
        matching: find.text('Sumber 2'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('without any source the page still opens', (tester) async {
    await openSources(tester, const []);
    expect(find.text('Sumber anime'), findsOneWidget);
    expect(find.textContaining('Sumber 1'), findsNothing);
  });
}
