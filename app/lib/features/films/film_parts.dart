import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/media_rail.dart';
import '../detail/folk/folk_board.dart';
import '../detail/folk/folk_lists.dart';
import '../profile/profile_doors.dart';
import '../profile/profile_request.dart';
import 'film_cards.dart';
import 'film_folk.dart';

List<Widget> filmPeopleParts(BuildContext context, FilmDetailDto detail) {
  void open(ProfileRequest request) => openProfile(context, request);
  final crew = [
    ...crewFolk(detail.facts.crew, open),
    ...firmFolk(detail.facts.firms, open),
  ];
  return [
    for (final (title, entries) in [
      ('Pemeran', castEntries(detail.cast, open)),
      ('Di balik layar', plainEntries(crew)),
    ])
      if (entries.isNotEmpty)
        SliverToBoxAdapter(
          child: FolkBoard(title: title, entries: entries),
        ),
  ];
}

class FilmRelatedPart extends StatelessWidget {
  const FilmRelatedPart({super.key, required this.films});

  final List<FilmCardDto> films;

  @override
  Widget build(BuildContext context) =>
      SliverToBoxAdapter(child: FilmRelatedRail(films: films));
}

class FilmRelatedRail extends StatelessWidget {
  const FilmRelatedRail({super.key, required this.films});

  final List<FilmCardDto> films;

  @override
  Widget build(BuildContext context) => MediaRail(
    title: 'Mirip dengan ini',
    cards: [for (final film in films) filmCard(film)],
    onTap: (card) =>
        context.push<void>(Routes.film, extra: filmRefOf(card.reference)),
  );
}
