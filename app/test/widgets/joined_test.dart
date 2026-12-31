import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/number_text.dart';
import 'package:kolektaku/core/theme/app_icons.dart';
import 'package:kolektaku/widgets/joined_buttons.dart';
import 'package:kolektaku/widgets/joined_cell.dart';
import 'package:kolektaku/widgets/joined_pick.dart';
import 'package:kolektaku/widgets/joined_toggles.dart';

import '../support/screen_shots.dart';
import 'widget_harness.dart';

const _desktop = Size(1440, 900);
const List<JoinedOption<String>> _kinds = [
  (value: '', label: 'Semua', count: 1357),
  (value: 'anime', label: 'Anime', count: 860),
  (value: 'series', label: 'Series', count: 401),
  (value: 'film', label: 'Film', count: 96),
];

Widget _at(Widget child, {double? width}) => Align(
  alignment: Alignment.topLeft,
  child: SizedBox(width: width, child: child),
);

Widget _pick(ValueChanged<String> onChanged) =>
    JoinedPick(options: _kinds, selected: '', onChanged: onChanged);

void main() {
  setUpAll(loadDesignFonts);

  test('numbers are grouped the Indonesian way', () {
    expect(groupedNumber(96), '96');
    expect(groupedNumber(1357), '1.357');
    expect(groupedNumber(1234567), '1.234.567');
  });

  test('cells grow evenly and shrink by the length of their words', () {
    expect(joinedWidths([40, 60], 200), [90, 110]);
    expect(joinedWidths([40, 60], 138), [closeTo(60, 0.01), closeTo(78, 0.01)]);
    expect(joinedWidths([40, 60], 100), isNull);
  });

  testWidgets('phone: the pick fills the row and shares what is left', (
    tester,
  ) async {
    await pumpAtSize(tester, _at(_pick((_) {}), width: 358));
    final cells = [
      for (var at = 0; at < 4; at++)
        tester.getRect(find.byType(JoinedCell).at(at)),
    ];
    expect(cells.last.right, closeTo(358, 0.5));
    expect(cells[1].left - cells[0].right, closeTo(3, 0.01));
    expect(cells.first.height, 44);
    expect(tester.getTopLeft(find.text('Anime')).dx, closeTo(113.83, 1));
    expect(tester.getTopLeft(find.text('Film')).dx, closeTo(297.66, 1.2));
  });

  testWidgets('wide: the pick is only as wide as its words', (tester) async {
    await pumpAtSize(tester, _at(_pick((_) {})), size: _desktop);
    expect(tester.getTopLeft(find.text('Anime')).dx, closeTo(150.3, 1));
    expect(tester.getTopLeft(find.text('Film')).dx, closeTo(381, 1.5));
  });

  testWidgets('a tap picks the option', (tester) async {
    final picked = <String>[];
    await pumpAtSize(tester, _at(_pick(picked.add), width: 358));
    await tester.tap(find.text('Series'));
    expect(picked, ['series']);
  });

  testWidgets('large text scrolls instead of overflowing', (tester) async {
    await pumpAtSize(
      tester,
      MediaQuery(
        data: const MediaQueryData(
          size: phoneSmall,
          textScaler: TextScaler.linear(1.3),
        ),
        child: _at(_pick((_) {}), width: 328),
      ),
      size: phoneSmall,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('toggles show words only on a desktop', (tester) async {
    var taps = 0;
    final toggles = JoinedToggles(
      toggles: [
        (
          key: const Key('mine'),
          label: 'Punyaku',
          icon: AppIcons.bookmark,
          on: false,
          onTap: () => taps++,
        ),
        (
          key: const Key('past'),
          label: 'Sebelumnya',
          icon: AppIcons.history,
          on: true,
          onTap: () {},
        ),
      ],
    );
    await pumpAtSize(tester, _at(toggles));
    expect(tester.getSize(find.byType(JoinedToggles)), const Size(91, 44));
    expect(find.text('Punyaku'), findsNothing);
    await tester.tap(find.byKey(const Key('mine')));
    expect(taps, 1);
    await pumpAtSize(tester, _at(toggles), size: _desktop);
    expect(find.text('Punyaku'), findsOneWidget);
  });

  testWidgets('joined buttons: main action beside a 64 wide save', (
    tester,
  ) async {
    var plays = 0;
    var saves = 0;
    await pumpAtSize(
      tester,
      _at(
        JoinedButtons(
          main: (
            key: const Key('play'),
            label: 'Lanjut episode 12',
            icon: AppIcons.play,
            onTap: () => plays++,
          ),
          sides: [
            (
              key: const Key('save'),
              label: 'Simpan ke Koleksi',
              icon: AppIcons.bookmark,
              on: false,
              onTap: () => saves++,
            ),
          ],
        ),
        width: 358,
      ),
    );
    expect(
      tester.getRect(find.byKey(const Key('play'))),
      const Rect.fromLTWH(0, 0, 291, 54),
    );
    expect(
      tester.getRect(find.byKey(const Key('save'))),
      const Rect.fromLTWH(294, 0, 64, 54),
    );
    expect(
      tester.getTopLeft(find.text('Lanjut episode 12')).dx,
      closeTo(91.86, 1),
    );
    await tester.tap(find.byKey(const Key('play')));
    await tester.tap(find.byKey(const Key('save')));
    expect((plays, saves), (1, 1));
  });
}
