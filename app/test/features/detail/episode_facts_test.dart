import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/episode_info_map.dart';
import 'package:kolektaku/features/detail/episode_row.dart';
import 'package:kolektaku/src/rust/dto/episodes.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/widgets/score_badge.dart';

import '../../support/screen_harness.dart';

const _info = EpisodeInfoDto(
  number: 7,
  title: 'Say My Name',
  overview: 'Walter mengambil alih.',
  minutes: 47,
  airDay: 15582,
  score: 9.1,
);

EpisodeRow _row({EpisodeInfoDto? info = _info, bool brief = false}) =>
    EpisodeRow(
      unit: const UnitDto(id: '7', number: 7, label: 'Episode 7'),
      kind: MediaKindDto.anime,
      info: info,
      brief: brief,
      onTap: () {},
    );

Future<void> _show(WidgetTester tester, Widget row) =>
    ScreenHarness().pump(tester, SingleChildScrollView(child: row));

void main() {
  test('length and date read as one line', () {
    expect(episodeMeta(_info), '47 menit · 30 Agu 2012');
    expect(episodeMeta(null), '');
  });

  testWidgets('an episode shows its rating, facts and story', (tester) async {
    await _show(tester, _row());
    expect(find.byType(ScoreBadge), findsOneWidget);
    expect(find.text('9.1'), findsOneWidget);
    expect(find.text('Episode 7 · 47 menit · 30 Agu 2012'), findsOneWidget);
    expect(find.text('Walter mengambil alih.'), findsOneWidget);
  });

  testWidgets('a brief card keeps the rating and its fixed height', (
    tester,
  ) async {
    await _show(tester, _row(brief: true));
    expect(find.text('9.1'), findsOneWidget);
    expect(find.text('Walter mengambil alih.'), findsNothing);
    expect(tester.getSize(find.byType(EpisodeRow)).height, episodeRowHeight);
  });

  testWidgets('an unrated episode has no badge', (tester) async {
    await _show(tester, _row(info: null));
    expect(find.byType(ScoreBadge), findsNothing);
  });
}
