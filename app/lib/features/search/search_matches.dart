import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/profile.dart';
import '../../src/rust/dto/profile_summary.dart';
import 'match_grid.dart';
import '../detail/detail_request.dart';
import '../profile/profile_request.dart';
import 'people_search_providers.dart';
import 'person_row.dart';
import 'search_seed.dart';
import '../films/film_matches.dart';

const matchMinQuery = 3;

class SearchMatches extends ConsumerWidget {
  const SearchMatches({super.key, required this.query});

  final String query;

  List<ProfileSummaryDto> _people(
    WidgetRef ref,
    ProfileKindDto kind,
    String text,
  ) {
    final asked = ref.watch(peopleMatchesProvider((kind: kind, text: text)));
    return asked.value ?? const [];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = query.trim();
    if (text.length < matchMinQuery) return const SizedBox.shrink();
    final studios = _people(ref, ProfileKindDto.studio, text);
    final characters = _people(ref, ProfileKindDto.character, text);
    final staff = _people(ref, ProfileKindDto.staff, text);
    final manga = ref.watch(mangaMatchesProvider(text)).value ?? const [];
    final novels = ref.watch(novelMatchesProvider(text)).value ?? const [];
    final films = ref.watch(filmMatchesProvider(text)).value ?? const [];
    final found =
        films.isNotEmpty ||
        studios.isNotEmpty ||
        characters.isNotEmpty ||
        staff.isNotEmpty ||
        manga.isNotEmpty ||
        novels.isNotEmpty;
    if (!found) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _People(title: 'Studio', people: studios),
        _People(title: 'Karakter', people: characters),
        _People(title: 'Staf', people: staff),
        FilmMatches(films: films, text: text),
        if (manga.isNotEmpty)
          _grid(context, ref, MediaKindDto.manga, 'Komik', manga, text),
        if (novels.isNotEmpty)
          _grid(context, ref, MediaKindDto.novel, 'Novel', novels, text),
        const _Heading('Anime'),
      ],
    );
  }
}

Widget _grid(
  BuildContext context,
  WidgetRef ref,
  MediaKindDto kind,
  String title,
  List<MediaCardDto> cards,
  String text,
) {
  return MatchGrid(
    key: Key('${kind.name}-matches'),
    title: title,
    cards: cards,
    onTap: (card) => context.push(
      Routes.detail,
      extra: DetailRequest(kind: kind, reference: card.reference),
    ),
    onSeeAll: () =>
        openSearchWith(context, ref, SearchSeed(kind: kind, query: text)),
  );
}

class _People extends StatelessWidget {
  const _People({required this.title, required this.people});

  final String title;
  final List<ProfileSummaryDto> people;

  @override
  Widget build(BuildContext context) {
    if (people.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(title),
        for (final person in people)
          PersonRow(
            key: ValueKey('${person.kind.name}-${person.id}'),
            person: person,
            onTap: () => context.push(
              Routes.profile,
              extra: ProfileRequest.summary(person),
            ),
          ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        Spacing.sm,
        Spacing.screenGutter,
        Spacing.xs,
      ),
      child: Text(text, style: ShadTheme.of(context).textTheme.sectionTitle),
    );
  }
}
