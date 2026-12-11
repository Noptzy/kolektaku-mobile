import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/home.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import 'gateway_providers.dart';

final homeProvider = FutureProvider.family<HomeDto, MediaKindDto>((
  ref,
  kind,
) async {
  final gateway = ref.watch(catalogGatewayProvider);
  final sections = <HomeSectionDto>[];
  final notices = <NoticeDto>[];
  Object? firstError;
  var answered = false;
  for (final part in HomePartDto.values) {
    try {
      final outcome = await gateway.homePart(kind, part);
      answered = true;
      sections.addAll(outcome.sections);
      notices.addAll(outcome.notices);
    } on Object catch (error) {
      firstError ??= error;
    }
  }
  if (!answered && firstError != null) throw firstError;
  return HomeDto(sections: sections, notices: notices);
});

final genresProvider = FutureProvider.family<List<GenreDto>, MediaKindDto>(
  (ref, kind) => ref.watch(catalogGatewayProvider).genres(kind),
);

final genreCoversProvider =
    FutureProvider.family<Map<String, String>, MediaKindDto>((ref, kind) async {
      final genres = await ref.watch(genresProvider(kind).future);
      if (genres.isEmpty) return const {};
      try {
        final covers = await ref.watch(catalogGatewayProvider).genreCovers(
          kind,
          [for (final genre in genres) genre.name],
        );
        return {for (final cover in covers) cover.genre: cover.coverUrl};
      } on Object {
        return const {};
      }
    });

final continueProvider = FutureProvider.family<List<ProgressDto>, MediaKindDto>(
  (ref, kind) => ref.watch(libraryGatewayProvider).continueList(kind),
);
