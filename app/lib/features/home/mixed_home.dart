import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';
import '../../widgets/media_rail.dart';
import 'hero/hero_item.dart';
import 'hero/home_hero.dart';
import 'home_actions.dart';
import 'home_rows.dart';
import 'ranks_shelf.dart';
import 'resume_rail.dart';

const _phoneRise = 18.0;
const _noHeroGap = 16.0;

class MixedHome extends StatelessWidget {
  const MixedHome({
    super.key,
    required this.homes,
    required this.focus,
    required this.resume,
    required this.actions,
    this.heroAutoPlay,
  });

  final Map<TitleKind, HomeDto?> homes;
  final TitleKind focus;
  final List<ProgressDto> resume;
  final HomeActions actions;
  final Duration? heroAutoPlay;

  Widget _row(HomeRow row) => MediaRail(
    key: ValueKey(row.title),
    title: row.title,
    cards: row.cards,
    onTap: (card) => actions.onOpen(row.kind, card),
    onAll: () => actions.onAll(row.scope),
  );

  double _topGap(BuildContext context, ScreenRoom room, bool hasHero) {
    if (hasHero) return room.wide ? 0 : _phoneRise;
    return MediaQuery.paddingOf(context).top + _noHeroGap;
  }

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final hero = heroItems(homes: homes, focus: focus, started: resume);
    final rows = homeRows(homes: homes, focus: focus);
    final ranked = bestRanked(homes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hero.isNotEmpty)
          HomeHero(
            autoPlay: heroAutoPlay,
            items: hero,
            onOpen: (item) => actions.onOpen(item.kind, item.card),
            onPlay: actions.onPlay,
          ),
        SizedBox(height: _topGap(context, room, hero.isNotEmpty)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: room.sectionGap,
          children: [
            if (resume.isNotEmpty)
              ResumeRail(
                items: resume,
                onOpen: actions.onResume,
                onHold: actions.onTitle,
              ),
            for (final row in rows.take(1)) _row(row),
            if (ranked.isNotEmpty)
              RanksShelf(
                ranked: ranked,
                onTap: (one) => actions.onOpen(one.kind, one.card),
              ),
            for (final row in rows.skip(1)) _row(row),
          ],
        ),
      ],
    );
  }
}
