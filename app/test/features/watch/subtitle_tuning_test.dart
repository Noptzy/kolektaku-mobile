import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/subtitle_style.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';
import 'package:kolektaku/features/watch/player/player_settings_button.dart';
import 'package:kolektaku/features/watch/player/subtitle_overlay.dart';
import 'package:kolektaku/features/watch/player/subtitle_shift_page.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';
import 'package:kolektaku/widgets/option_chip.dart';

import '../../support/screen_harness.dart';
import 'player_extras_ui_support.dart';
import 'player_settings_support.dart';

const _line = Key('subtitle-line');

class _Player extends ConsumerWidget {
  const _Player(this.session);

  final PlayerSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Stack(
    children: [
      SubtitleOverlay(
        session: session,
        settings: ref.watch(currentSettingsProvider),
        lifted: false,
      ),
      PlayerSettingsButton(session: session, onInteract: () {}),
    ],
  );
}

Future<void> _row(WidgetTester tester, String id) async {
  await openSettings(tester);
  await tester.tap(find.byKey(Key('settings-row-$id')));
  await tester.pumpAndSettle();
}

void main() {
  test('the shift has words and an end', () {
    expect(shiftLabel(Duration.zero), 'Pas');
    expect(shiftLabel(shiftStep), 'Lebih lambat 0,5 dtk');
    expect(shiftLabel(-shiftStep * 3), 'Lebih cepat 1,5 dtk');
    expect(shiftedBy(longestShift, shiftStep), longestShift);
    expect(shiftedBy(-longestShift, -shiftStep), -longestShift);
  });

  testWidgets('a later subtitle waits and an earlier one comes sooner', (
    tester,
  ) async {
    final (engine, session) = await show(
      tester,
      subtitles: [sub('Indonesian', 'id')],
      controlsVisible: false,
    );
    engine.emit(position: const Duration(milliseconds: 1200));
    await tester.pump();
    expect(find.byKey(_line), findsOneWidget);
    session.extras.subtitleShift.value = shiftStep;
    await tester.pump();
    expect(find.byKey(_line), findsNothing);
    engine.emit(position: const Duration(milliseconds: 600));
    session.extras.subtitleShift.value = -shiftStep;
    await tester.pump();
    expect(find.byKey(_line), findsOneWidget);
  });

  testWidgets('the timing buttons move the subtitle', (tester) async {
    final (_, session) = await show(
      tester,
      subtitles: [sub('Indonesian', 'id')],
    );
    await _row(tester, 'subtitle-shift');
    await tester.tap(find.byKey(const Key('subtitle-later')));
    await tester.tap(find.byKey(const Key('subtitle-later')));
    await tester.pumpAndSettle();
    expect(find.text('Lebih lambat 1,0 dtk'), findsOneWidget);
    expect(session.extras.subtitleShift.value, const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('subtitle-in-sync')));
    await tester.pumpAndSettle();
    expect(session.extras.subtitleShift.value, Duration.zero);
  });

  testWidgets('a new look is saved and shown on the film at once', (
    tester,
  ) async {
    final (engine, session) = await show(
      tester,
      subtitles: [sub('Indonesian', 'id')],
    );
    await tester.pumpWidget(const SizedBox());
    final harness = ScreenHarness();
    await harness.pump(tester, _Player(session));
    engine.emit(position: const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    await _row(tester, 'subtitle-look');
    await tester.tap(find.widgetWithText(OptionChip, 'Besar'));
    await tester.tap(find.byKey(const Key('swatch-SubtitleColorDto.yellow')));
    await tester.pumpAndSettle();
    final style = tester.widget<Text>(find.byKey(_line)).style!;
    expect(style.fontSize, 16 * subtitleScale(SubtitleSizeDto.large));
    expect(style.color, subtitleInk(SubtitleColorDto.yellow));
    expect(harness.settings.stored.subtitleSize, SubtitleSizeDto.large);
  });

  testWidgets('look and timing leave the menu with the subtitle', (
    tester,
  ) async {
    final (_, session) = await show(
      tester,
      subtitles: [sub('Indonesian', 'id')],
    );
    await openSettings(tester);
    expect(find.byKey(const Key('settings-row-subtitle-look')), findsOneWidget);
    await session.extras.pickSubtitle(null);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-row-subtitle-look')), findsNothing);
    expect(find.byKey(const Key('settings-row-subtitle-shift')), findsNothing);
    expect(find.byKey(const Key('settings-row-subtitle')), findsOneWidget);
  });
}
