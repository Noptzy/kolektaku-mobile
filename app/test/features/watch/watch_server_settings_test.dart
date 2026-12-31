import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'player_settings_support.dart';
import 'watch_harness.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('the server page of the player menu', () {
    testWidgets('lists the servers inside the menu', (tester) async {
      final harness = WatchHarness();
      await harness.open(tester);
      await openServers(tester);
      expect(find.byKey(const Key('player-menu-back')), findsOneWidget);
      final sheet = find.byKey(playerMenu);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Server 1')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Server 2')),
        findsOneWidget,
      );
    });

    testWidgets('picking a server closes the sheet and reopens the video', (
      tester,
    ) async {
      final harness = WatchHarness();
      await harness.open(tester);
      await openServers(tester);
      await tester.tap(find.byKey(const Key('server-option-srv2')));
      await tester.pumpAndSettle();
      expect(harness.resolvedServers.last, 'srv2');
      expect(find.byKey(playerMenu), findsNothing);
    });

    testWidgets('can also try another source from the same page', (
      tester,
    ) async {
      final harness = WatchHarness();
      await harness.open(tester);
      await openServers(tester);
      await tester.tap(find.byKey(const Key('other-source-option')));
      await settle(tester);
      expect(harness.excluded.last, ['a']);
    });

    testWidgets('the back arrow returns to the settings list', (tester) async {
      final harness = WatchHarness();
      await harness.open(tester);
      await openServers(tester);
      await tester.tap(find.byKey(const Key('player-menu-back')));
      await tester.pumpAndSettle();
      expect(find.text('Lainnya'), findsOneWidget);
      expect(find.byKey(const Key('server-option-srv2')), findsNothing);
    });
  });
}
