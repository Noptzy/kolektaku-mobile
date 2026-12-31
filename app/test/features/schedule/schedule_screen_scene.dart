import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/schedule_providers.dart';
import 'package:kolektaku/features/schedule/schedule_screen.dart';
import 'package:kolektaku/src/rust/dto/schedule.dart';

import '../../support/screen_harness.dart';
import 'schedule_support.dart';

final today = DateTime(2026, 12, 30);

List<ScheduledTitleDto> week() => [
  anime(9, DateTime(2026, 12, 29, 22), name: 'Kemarin Malam'),
  for (var id = 1; id <= 10; id++) anime(id + 20, DateTime(2026, 12, 30, 22)),
  series(3, DateTime(2026, 12, 31), episodeName: 'Get Yancy'),
  movie(4, DateTime(2027, 1, 2)),
];

Future<ScreenHarness> open(
  WidgetTester tester, {
  List<ScheduledTitleDto>? titles,
  void Function(ScreenHarness harness)? prepare,
  Size size = const Size(390, 844),
}) async {
  final harness = ScreenHarness();
  harness.schedule.titles = titles ?? week();
  prepare?.call(harness);
  await harness.pump(
    tester,
    const ScheduleScreen(),
    size: size,
    extra: [clockProvider.overrideWithValue(() => wednesday)],
  );
  return harness;
}

Future<void> tapToggle(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(Key('schedule-$name')));
  await tester.pumpAndSettle();
}
