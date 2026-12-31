import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/schedule_providers.dart';

import '../../support/screen_harness.dart';

void main() {
  test('the schedule runs from yesterday until seven days ahead', () async {
    final harness = ScreenHarness();
    final box = ProviderContainer(
      overrides: [
        ...harness.overrides,
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 31, 23, 59)),
      ],
    );
    addTearDown(box.dispose);
    await box.read(scheduleProvider.future);
    expect(harness.schedule.asked, [
      (DateTime(2026, 12, 30), DateTime(2027, 1, 8)),
    ]);
  });
}
