import 'package:flutter/widgets.dart';

import '../../../src/rust/dto/credits.dart';
import '../../../src/rust/dto/studio.dart';
import '../../../widgets/media_rail.dart';
import '../../../widgets/summary_card.dart';
import '../detail_actions.dart';
import '../folk/folk_board.dart';
import '../folk/folk_lists.dart';

List<Widget> peopleParts(
  MediaDetailDto detail,
  DetailActions actions, {
  required ValueChanged<StudioRefDto> onStudio,
}) {
  final kind = detail.summary.kind;
  final cast = characterEntries(detail.characters, kind, actions.openProfile);
  final crew = [
    ...staffFolk(detail.staff, actions.openProfile),
    ...studioFolk(detail.studios, onStudio),
  ];
  return [
    if (cast.isNotEmpty)
      SliverToBoxAdapter(
        child: FolkBoard(
          title: castTitle(kind),
          entries: cast,
          paired: cast.any((entry) => entry.voice != null),
        ),
      ),
    if (crew.isNotEmpty)
      SliverToBoxAdapter(
        child: FolkBoard(title: 'Di balik layar', entries: plainEntries(crew)),
      ),
  ];
}

List<Widget> shelfParts(MediaDetailDto detail, DetailActions actions) => [
  for (final (title, titles) in [
    ('Terkait', [for (final one in detail.relations) one.media]),
    ('Mirip dengan ini', detail.recommendations),
  ])
    if (titles.isNotEmpty)
      SliverToBoxAdapter(
        child: MediaRail(
          title: title,
          cards: [for (final one in titles) cardFromSummary(one)],
          onTap: (card) => actions.openSummary(
            titles.firstWhere((one) => one.id == card.reference.id),
          ),
        ),
      ),
];
