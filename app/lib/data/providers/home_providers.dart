import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/home.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../gateways/catalog_gateway.dart';
import 'gateway_providers.dart';

const _askedParts = [HomePartDto.top, HomePartDto.rest];

Future<HomePartOutcomeDto?> _stored(
  CatalogGateway gateway,
  MediaKindDto kind,
  HomePartDto part,
) async {
  try {
    final stored = await gateway.homeStored(kind, part);
    return stored == null || stored.sections.isEmpty ? null : stored;
  } on Object {
    return null;
  }
}

final homeProvider = FutureProvider.family<HomeDto, MediaKindDto>((
  ref,
  kind,
) async {
  final gateway = ref.watch(catalogGatewayProvider);
  final sections = <HomeSectionDto>[];
  final notices = <NoticeDto>[];
  Object? firstError;
  var answered = false;
  for (final part in _askedParts) {
    try {
      final outcome =
          await _stored(gateway, kind, part) ??
          await gateway.homePart(kind, part);
      answered = true;
      sections.addAll(outcome.sections);
      notices.addAll(outcome.notices);
    } on Object catch (error) {
      firstError ??= error;
    }
  }
  if (!answered && firstError != null) throw firstError;
  final latest = await _stored(gateway, kind, HomePartDto.latest);
  sections.addAll(latest?.sections ?? const []);
  return HomeDto(sections: sections, notices: notices);
});

final continueProvider = FutureProvider.family<List<ProgressDto>, MediaKindDto>(
  (ref, kind) => ref.watch(libraryGatewayProvider).continueList(kind),
);
