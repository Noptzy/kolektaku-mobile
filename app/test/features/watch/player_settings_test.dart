import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/app_icons.dart';
import 'package:kolektaku/features/watch/player/menu/menu_item.dart';
import 'package:kolektaku/features/watch/player/player_settings.dart';

import '../../widgets/widget_harness.dart';
import 'player_extras_ui_support.dart';
import 'player_settings_support.dart';

const _tools = ['audio', 'subtitle', 'quality', 'speed', 'more'];

Finder _tool(String id) => find.byKey(Key('tool-$id'));

void main() {
  group('the tools on the player', () {
    testWidgets('stand in one row next to the back button', (tester) async {
      await show(
        tester,
        subtitles: [sub('Indonesian', 'id')],
        qualities: adaptive,
        audioPage: stubPage,
      );
      final places = [for (final id in _tools) tester.getRect(_tool(id))];
      for (final (index, place) in places.indexed) {
        expect(place.size, const Size.square(44), reason: _tools[index]);
        expect(place.top, places.first.top, reason: _tools[index]);
        if (index > 0) expect(place.left, places[index - 1].right);
      }
      final back = tester.getRect(find.byKey(const Key('back')));
      expect(back.center.dy, places.first.center.dy);
    });

    testWidgets('only offer what this video can change', (tester) async {
      await show(tester);
      expect(_tool('speed'), findsOneWidget);
      expect(_tool('more'), findsOneWidget);
      for (final id in ['audio', 'subtitle', 'quality']) {
        expect(_tool(id), findsNothing, reason: id);
      }
    });

    testWidgets('open their own menu with the value of now chosen', (
      tester,
    ) async {
      await show(tester);
      await openTool(tester, 'speed');
      expect(find.byKey(playerMenu), findsOneWidget);
      expect(find.text('Kecepatan'), findsOneWidget);
      expect(isChosen(tester, 'Normal'), isTrue);
      expect(isChosen(tester, '1.5x'), isFalse);
      expect(find.byKey(const Key('option-1.75x')), findsOneWidget);
    });

    testWidgets('picking applies the value and closes the menu', (
      tester,
    ) async {
      final (_, session) = await show(tester);
      await openTool(tester, 'speed');
      await tester.tap(find.byKey(const Key('option-1.5x')));
      await tester.pumpAndSettle();
      expect(session.engine.snapshot.value.speed, 1.5);
      expect(find.byKey(playerMenu), findsNothing);
    });

    testWidgets('the system back closes the menu', (tester) async {
      await show(tester);
      await openTool(tester, 'speed');
      await systemBack(tester);
      expect(find.byKey(playerMenu), findsNothing);
    });
  });

  group('the place of the menu', () {
    testWidgets('on a phone it rises from the bottom edge', (tester) async {
      await show(tester);
      await openTool(tester, 'speed');
      final menu = tester.getRect(find.byKey(playerMenu));
      expect(menu.bottom, phoneLarge.height);
      expect(menu.width, phoneLarge.width);
    });

    testWidgets('on a wide window it hangs under its button', (tester) async {
      await show(tester, size: const Size(1280, 800));
      final button = tester.getRect(_tool('speed'));
      await openTool(tester, 'speed');
      final menu = tester.getRect(find.byKey(playerMenu));
      expect(menu.width, 280);
      expect(menu.height, lessThanOrEqualTo(320));
      expect(menu.top, button.top + 52);
      expect(menu.right, closeTo(button.right, 1));
    });
  });

  group('the menu named Lainnya', () {
    testWidgets('holds the subtitle look and timing', (tester) async {
      await show(tester, subtitles: [sub('Indonesian', 'id')]);
      await openMore(tester);
      expect(find.text('Lainnya'), findsOneWidget);
      for (final id in ['subtitle-look', 'subtitle-shift']) {
        final row = find.byKey(Key('settings-row-$id'));
        expect(row, findsOneWidget, reason: id);
        expect(
          find.descendant(of: row, matching: find.byIcon(AppIcons.right)),
          findsOneWidget,
        );
      }
      expect(find.byKey(const Key('settings-row-speed')), findsNothing);
    });

    testWidgets('a page opens in the same menu and goes back', (tester) async {
      await show(tester, subtitles: [sub('Indonesian', 'id')]);
      await openRow(tester, 'subtitle-shift');
      expect(find.text('Lainnya'), findsNothing);
      await tester.tap(find.byKey(const Key('player-menu-back')));
      await tester.pumpAndSettle();
      expect(find.text('Lainnya'), findsOneWidget);
      expect(find.byKey(const Key('player-menu-back')), findsNothing);
    });

    testWidgets('the system back goes to the list first, then closes', (
      tester,
    ) async {
      await show(tester, subtitles: [sub('Indonesian', 'id')]);
      await openRow(tester, 'subtitle-shift');
      await systemBack(tester);
      expect(find.text('Lainnya'), findsOneWidget);
      await systemBack(tester);
      expect(find.byKey(playerMenu), findsNothing);
    });

    testWidgets('no row wraps onto a second line', (tester) async {
      await show(tester, subtitles: [sub('Indonesian', 'id')]);
      await openMore(tester);
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(PlayerMenuItem),
          matching: find.byType(Text),
        ),
      )) {
        expect(text.maxLines, 1, reason: text.data);
      }
    });
  });

  group('values', () {
    testWidgets('a subtitle that is off reads Mati', (tester) async {
      final (_, session) = await show(
        tester,
        subtitles: [sub('Indonesian', 'id')],
      );
      session.extras.selectSubtitle(null);
      await tester.pump();
      await openTool(tester, 'subtitle');
      expect(isChosen(tester, 'Mati'), isTrue);
    });

    testWidgets('the resolution names the chosen track', (tester) async {
      final (_, session) = await show(tester, qualities: adaptive);
      expect(hasResolutions(session), isTrue);
      session.extras.selectTrack('b');
      await tester.pump();
      expect(resolutionValue(session), '720p');
    });

    testWidgets('one resolution means there is nothing to pick', (
      tester,
    ) async {
      final (_, session) = await show(tester);
      expect(hasResolutions(session), isFalse);
      expect(resolutionValue(session), 'Otomatis');
    });
  });
}
