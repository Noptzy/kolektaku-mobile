import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/video_quality.dart';

import 'player_settings_support.dart';
import 'player_extras_ui_support.dart';

void main() {
  testWidgets('a stream without subtitles has no subtitle setting', (
    tester,
  ) async {
    await show(tester);
    expect(find.byKey(const Key('tool-subtitle')), findsNothing);
  });

  testWidgets('the skip button shows inside the intro and jumps to its end', (
    tester,
  ) async {
    final (engine, _) = await show(tester);
    expect(find.byKey(const Key('skip-button')), findsNothing);
    engine.emit(position: const Duration(seconds: 80), playing: true);
    await tester.pump();
    expect(find.text('Lewati intro'), findsOneWidget);
    await tester.tap(find.byKey(const Key('skip-button')));
    await tester.pump();
    expect(engine.log, contains('seek 158'));
    expect(find.byKey(const Key('skip-button')), findsNothing);
  });

  testWidgets('the skip button is usable even when the controls are hidden', (
    tester,
  ) async {
    final (engine, _) = await show(tester, controlsVisible: false);
    engine.emit(position: const Duration(seconds: 80), playing: true);
    await tester.pump();
    expect(find.byKey(const Key('skip-button')), findsOneWidget);
  });

  testWidgets('on a small player it keeps clear of the round buttons', (
    tester,
  ) async {
    final (engine, _) = await show(tester, size: const Size(360, 203));
    engine.emit(position: const Duration(seconds: 80), playing: true);
    await tester.pumpAndSettle();
    final skip = tester.getRect(find.byKey(const Key('skip-button')));
    final next = tester.getRect(find.byKey(const Key('next-episode')));
    final full = tester.getRect(find.byKey(const Key('fullscreen')));
    expect(skip.overlaps(next), isFalse);
    expect(skip.bottom, lessThanOrEqualTo(full.center.dy));
  });

  testWidgets('an adaptive stream offers a resolution menu with auto first', (
    tester,
  ) async {
    final (engine, session) = await show(
      tester,
      qualities: const [
        VideoQuality(id: 'a', height: 1080, label: '1080p'),
        VideoQuality(id: 'b', height: 720, label: '720p'),
      ],
    );
    await openTool(tester, 'quality');
    expect(isChosen(tester, 'Otomatis'), isTrue);
    await tester.tap(find.byKey(const Key('option-720p')));
    await tester.pumpAndSettle();
    expect(engine.selectedQualities, ['b']);
    expect(session.extras.trackId.value, 'b');
    await openTool(tester, 'quality');
    expect(isChosen(tester, '720p'), isTrue);
  });

  testWidgets('a stream with a single resolution shows no resolution setting', (
    tester,
  ) async {
    await show(tester);
    expect(find.byKey(const Key('tool-quality')), findsNothing);
  });
}
