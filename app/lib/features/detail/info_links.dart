import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../src/rust/dto/credits.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/profile.dart';
import '../../src/rust/dto/sources.dart';
import '../../src/rust/dto/studio.dart';
import '../profile/profile_request.dart';
import '../search/search_filters.dart';
import '../search/search_seed.dart';
import 'face/title_facts.dart';
import 'info/info_cell.dart';
import 'info/info_rows.dart';

void searchFrom(BuildContext context, WidgetRef ref, SearchSeed seed) {
  openSearchWith(context, ref, seed);
}

void openGenre(BuildContext context, MediaKindDto kind, String genre) {
  context.push(
    Routes.genre,
    extra: (kind: kind, genre: GenreDto(slug: '', name: genre)),
  );
}

void openStudioFrom(BuildContext context, WidgetRef ref, StudioRefDto studio) {
  final id = studio.id;
  if (id == null) {
    openSearchWith(context, ref, SearchSeed(query: studio.name));
    return;
  }
  context.push(
    Routes.profile,
    extra: ProfileRequest(
      kind: ProfileKindDto.studio,
      id: id,
      name: studio.name,
    ),
  );
}

VoidCallback? factDoor(
  BuildContext context,
  WidgetRef ref,
  MediaSummaryDto summary,
  TitleFact fact,
) {
  final kind = summary.kind;
  switch (fact.kind) {
    case FactKind.format:
      final format = formatSeedOf(summary.format);
      if (format == SearchFormat.all) return null;
      return () =>
          searchFrom(context, ref, SearchSeed(kind: kind, format: format));
    case FactKind.status:
      final airing = airingSeedOf(summary.status);
      if (airing.apiName == null) return null;
      return () =>
          searchFrom(context, ref, SearchSeed(kind: kind, airing: airing));
    case FactKind.plain:
      return null;
  }
}

InfoDoor infoDoors(
  BuildContext context,
  WidgetRef ref,
  MediaDetailDto detail,
) => (row, value) {
  if (row.field == InfoField.studios) {
    final studio = detail.studios.where((one) => one.name == value).firstOrNull;
    if (studio == null) return null;
    return () => openStudioFrom(context, ref, studio);
  }
  if (row.field != InfoField.source) return null;
  final origin = originSeedOf(detail.source);
  if (origin.apiName == null) return null;
  return () => searchFrom(
    context,
    ref,
    SearchSeed(kind: detail.summary.kind, origin: origin),
  );
};
