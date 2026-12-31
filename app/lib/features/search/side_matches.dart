import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/title_kind.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/profile.dart';
import '../../src/rust/dto/profile_summary.dart';
import '../films/film_cards.dart';
import '../films/film_matches.dart';
import 'found_title.dart';
import 'people_search_providers.dart';

typedef SideMatches = ({
  List<List<FoundTitle>> titles,
  Map<ProfileKindDto, List<ProfileSummaryDto>> people,
  bool waiting,
  bool asking,
});

const matchMinQuery = 3;
const matchPatience = Duration(milliseconds: 1500);
const noSideMatches = (
  titles: <List<FoundTitle>>[],
  people: <ProfileKindDto, List<ProfileSummaryDto>>{},
  waiting: false,
  asking: false,
);
const _people = [
  ProfileKindDto.studio,
  ProfileKindDto.character,
  ProfileKindDto.staff,
];

final _patienceProvider = FutureProvider.autoDispose.family<void, String>((
  ref,
  text,
) {
  final done = Completer<void>();
  final timer = Timer(matchPatience, done.complete);
  ref.onDispose(timer.cancel);
  return done.future;
});

final sideMatchesProvider = Provider.autoDispose.family<SideMatches, String>((
  ref,
  text,
) {
  if (text.length < matchMinQuery) return noSideMatches;
  final films = ref.watch(filmMatchesProvider(text));
  final comics = ref.watch(mangaMatchesProvider(text));
  final novels = ref.watch(novelMatchesProvider(text));
  final people = {
    for (final kind in _people)
      kind: ref.watch(peopleMatchesProvider((kind: kind, text: text))),
  };
  final asking = [films, comics, novels, ...people.values];
  final waiting = asking.any((one) => one.isLoading);
  return (
    titles: [
      for (final kind in FilmKindDto.values)
        titlesOf(TitleKind.film, [
          for (final film in films.value ?? const <FilmCardDto>[])
            if (film.reference.kind == kind) filmCard(film),
        ]),
      titlesOf(TitleKind.manga, comics.value ?? const []),
      titlesOf(TitleKind.novel, novels.value ?? const []),
    ],
    people: {
      for (final MapEntry(key: kind, value: found) in people.entries)
        kind: found.value ?? const [],
    },
    waiting: waiting && ref.watch(_patienceProvider(text)).isLoading,
    asking: waiting,
  );
});
