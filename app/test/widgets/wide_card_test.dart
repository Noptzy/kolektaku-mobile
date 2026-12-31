import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/score_badge.dart';
import 'package:kolektaku/widgets/wide_art.dart';
import 'package:kolektaku/widgets/wide_card.dart';

import '../support/screen_shots.dart';
import 'widget_harness.dart';

const _data = WideCardData(
  title: 'Only Murders in the Building',
  score: 8,
  lead: 'Series',
  note: 'S6 E6',
  extra: 'London Bridges',
  genres: 'Komedi · Misteri',
  plot: 'Tiga tetangga menyelidiki pembunuhan di gedung mereka.',
);

Future<void> _show(
  WidgetTester tester,
  Widget card, {
  double width = 173,
  Size size = phoneLarge,
}) => pumpAtSize(
  tester,
  Align(
    alignment: Alignment.topLeft,
    child: SizedBox(width: width, child: card),
  ),
  size: size,
);

void main() {
  setUpAll(loadDesignFonts);

  testWidgets('stacked: every line sits where the design puts it', (
    tester,
  ) async {
    await _show(tester, const WideCard(data: _data));
    expect(
      tester.getSize(find.byType(WideArt)),
      within(distance: 0.1, from: const Size(173, 97.31)),
    );
    expect(tester.getTopLeft(find.text('Series')).dy, closeTo(107.31, 0.1));
    expect(tester.getTopLeft(find.text(_data.title)).dy, closeTo(127.31, 0.1));
    expect(tester.getSize(find.text(_data.title)).height, 42);
    expect(
      tester.getTopLeft(find.text('London Bridges')).dy,
      closeTo(171.31, 0.1),
    );
    expect(find.byType(ScoreBadge), findsOneWidget);
    expect(find.text(_data.plot!), findsNothing);
  });

  testWidgets('beside: words move next to the picture with the story', (
    tester,
  ) async {
    await _show(
      tester,
      const WideCard(data: _data, more: true, artWidth: 173),
      width: 358,
    );
    final art = tester.getRect(find.byType(WideArt));
    expect(art.width, 173);
    expect(tester.getTopLeft(find.text('Series')), const Offset(187, 4));
    expect(find.text(_data.plot!), findsOneWidget);
    expect(find.text(_data.genres!), findsNothing);
  });

  testWidgets('beside on a desktop also names the genres', (tester) async {
    await _show(
      tester,
      const WideCard(data: _data, more: true, artWidth: 300),
      width: 900,
      size: const Size(1440, 900),
    );
    expect(find.text(_data.genres!), findsOneWidget);
    expect(find.text(_data.plot!), findsOneWidget);
  });

  testWidgets('leaves out the lines it has nothing for', (tester) async {
    await _show(tester, const WideCard(data: WideCardData(title: 'Judul')));
    expect(find.byType(Text), findsOneWidget);
    expect(find.byType(ScoreBadge), findsNothing);
  });

  testWidgets('a tap opens the title', (tester) async {
    var taps = 0;
    await _show(tester, WideCard(data: _data, onTap: () => taps++));
    await tester.tap(find.byType(WideCard));
    expect(taps, 1);
  });

  testWidgets('long words and 130% text stay inside the card', (tester) async {
    await _show(
      tester,
      const MediaQuery(
        data: MediaQueryData(
          size: phoneLarge,
          textScaler: TextScaler.linear(1.3),
        ),
        child: WideCard(
          more: true,
          data: WideCardData(
            title: 'Judul yang sangat panjang sekali sampai tiga baris penuh',
            lead: 'Sudah tayang lama sekali',
            note: 'Musim 12 Episode 1.234 bagian kedua',
            plot: 'Cerita',
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
