import '../../core/job_names.dart';
import '../../src/rust/dto/film_profile.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/profile.dart';
import '../films/film_cards.dart';

final _voice = RegExp(r'\(voice\)');
final _self = RegExp(r'^(Self|Himself|Herself|Themselves)\b');

BigInt filmWorkId(FilmRefDto film) =>
    BigInt.from(film.id * 2 + (film.kind == FilmKindDto.series ? 1 : 0));

FilmRefDto filmOfWork(BigInt id) => FilmRefDto(
  kind: id.isOdd ? FilmKindDto.series : FilmKindDto.movie,
  id: (id >> 1).toInt(),
);

String partName(String part) =>
    part.replaceAll(_voice, '(suara)').replaceFirst(_self, 'Diri sendiri');

AppearanceDto _work(FilmWorkDto work) {
  final card = work.card;
  return AppearanceDto(
    media: MediaSummaryDto(
      id: filmWorkId(card.reference),
      kind: MediaKindDto.anime,
      titleRomaji: card.title,
      synonyms: const [],
      coverUrl: card.posterUrl,
      coverHdUrl: card.posterHdUrl,
      bannerUrl: card.backdropUrl,
      format: filmFormat(card.reference),
      year: card.year,
      score: card.score,
      genres: card.genres,
    ),
    characters: [
      if (work.character case final part?) partName(part),
      if (work.job case final job?) jobLabel(job),
    ],
    voiced: const [],
    bannerUrl: card.backdropUrl,
    coverHdUrl: card.posterHdUrl,
    synopsis: card.overview,
  );
}

ProfileDto profileOfFilmMaker(FilmProfileDto maker) => ProfileDto(
  id: maker.id,
  name: maker.name,
  imageUrl: maker.imageUrl,
  description: maker.about,
  facts: maker.facts,
  links: maker.links,
  appearances: [for (final work in maker.works) _work(work)],
);
