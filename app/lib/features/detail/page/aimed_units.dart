import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/rust/dto/library.dart';
import '../../../src/rust/dto/sources.dart';
import '../cta_plan.dart';
import '../detail_info.dart';
import '../detail_providers.dart';
import '../detail_request.dart';
import '../detail_units.dart';
import '../maybe_match.dart';
import '../release_note.dart';

const _waiting = CtaPlan(label: 'Memuat...', enabled: false);

class AimedUnits {
  const AimedUnits({
    required this.request,
    required this.view,
    required this.info,
    required this.units,
    required this.plan,
    this.checking = false,
    this.onQuick = false,
    this.pickable = const [],
    this.last,
    this.descending = false,
    this.doubt,
    this.chosen,
  });

  final DetailRequest request;
  final DetailViewDto? view;
  final DetailInfo? info;
  final AsyncValue<UnitsDto> units;
  final CtaPlan plan;
  final bool checking;
  final bool onQuick;
  final List<SourceLinkDto> pickable;
  final ProgressDto? last;
  final bool descending;
  final SourceLinkDto? doubt;
  final String? chosen;

  List<SourceLinkDto> get _links => view?.catalog?.sources ?? const [];

  String? get current => units.value?.source ?? chosen;
  String? get playing => onQuick ? chosen : current;
  String? get wrongSource => onQuick ? _links.firstOrNull?.source : current;
  bool get manual => _links.any((link) => link.manual);
}

AimedUnits watchAimed(
  WidgetRef ref,
  DetailRequest request,
  AsyncValue<DetailViewDto> loaded,
  String? chosen,
) {
  final view = loaded.value;
  if (view == null) {
    final error = loaded.error;
    return AimedUnits(
      request: request,
      view: null,
      info: null,
      units: error == null
          ? const AsyncValue.loading()
          : AsyncValue.error(error, loaded.stackTrace ?? StackTrace.empty),
      plan: error == null ? _waiting : nothingToPlay,
    );
  }
  final info = DetailInfo.fromView(view, request.kind);
  final shown = watchUnits(ref, request, view, chosen);
  final units = shown.units;
  final last = ref.watch(lastProgressProvider(request)).value;
  final links = view.catalog?.sources ?? const <SourceLinkDto>[];
  return AimedUnits(
    request: request,
    view: view,
    info: info,
    units: units,
    checking: shown.checking,
    onQuick: shown.onQuick,
    pickable: pickableLinks(ref, view, request.kind),
    last: last,
    descending:
        ref.watch(unitOrderProvider(request)).value == UnitOrderDto.desc,
    chosen: chosen,
    doubt: shown.onQuick
        ? null
        : doubtfulLink(
            kind: request.kind,
            links: links,
            current: units.value?.source ?? chosen,
          ),
    plan: units.isLoading
        ? _waiting
        : planCta(
            kind: request.kind,
            units: units.value?.units ?? const [],
            last: last,
            isFilm: info.isFilm,
            unreleased: isUnreleased(info.status),
            releaseLabel: releaseDateLabel(info.startDate),
          ),
  );
}
