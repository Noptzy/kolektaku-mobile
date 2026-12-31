import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/parts/setting_segments.dart';
import 'package:kolektaku/features/settings/parts/setting_switch.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/features/settings/settings_page_screen.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';

import '../../support/screen_harness.dart';

const tallPhone = Size(390, 3200);

void stopMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

SourceStatusDto status(
  String id, {
  MediaKindDto kind = MediaKindDto.anime,
  bool enabled = true,
  bool skipped = false,
  String summary = '',
}) => SourceStatusDto(
  id: id,
  name: 'Rahasia $id',
  kind: kind,
  enabled: enabled,
  skipped: skipped,
  summary: summary,
);

Future<ScreenHarness> openPage(
  WidgetTester tester,
  String slug, {
  SettingsDto? stored,
  List<SourceStatusDto> sources = const [],
  Size size = tallPhone,
  String? spot,
  List<Override> extra = const [],
  ScreenHarness? harness,
}) async {
  stopMotion(tester);
  final rig = harness ?? ScreenHarness();
  rig.sources.statuses = sources;
  if (stored != null) rig.settings.stored = stored;
  await rig.pump(
    tester,
    SettingsPageScreen(slug: slug, spot: spot),
    size: size,
    extra: extra,
  );
  return rig;
}

Finder settingRow(SettingId id) => find.byKey(Key('setting-${id.name}'));

Finder _inside(SettingId id, Key key) =>
    find.descendant(of: settingRow(id), matching: find.byKey(key));

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> openRow(WidgetTester tester, SettingId id) =>
    _tap(tester, settingRow(id));

Future<void> choose(WidgetTester tester, SettingId id, String label) =>
    _tap(tester, _inside(id, Key('segment-$label')));

Future<void> pickSwatch(WidgetTester tester, SettingId id, Object value) =>
    _tap(tester, _inside(id, Key('swatch-$value')));

Future<void> run(WidgetTester tester, SettingId id) =>
    _tap(tester, find.byKey(Key('run-${id.name}')));

T chosen<T>(WidgetTester tester, SettingId id) => tester
    .widget<SettingSegments<T>>(
      find.descendant(
        of: settingRow(id),
        matching: find.byType(SettingSegments<T>),
      ),
    )
    .value;

bool isOn(WidgetTester tester, SettingId id) => tester
    .widget<SwitchFace>(
      find.descendant(of: settingRow(id), matching: find.byType(SwitchFace)),
    )
    .on;
