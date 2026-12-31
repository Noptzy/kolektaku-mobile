import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/gateway_providers.dart';
import '../../../data/providers/source_providers.dart';
import '../../../src/rust/dto/library.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/sources.dart';
import '../../downloads/download_launch.dart';
import '../detail_actions.dart';
import '../detail_info.dart';
import '../detail_providers.dart';
import '../related_section.dart';
import '../source_names.dart';
import '../source_sheet.dart';
import 'aimed_units.dart';
import 'title_tools.dart';

class UnitDeeds {
  const UnitDeeds({
    required this.context,
    required this.ref,
    required this.aim,
    required this.pageInfo,
    required this.onSource,
  });

  final BuildContext context;
  final WidgetRef ref;
  final AimedUnits aim;
  final DetailInfo pageInfo;
  final ValueChanged<String?> onSource;

  DetailActions get actions => DetailActions(
    context: context,
    ref: ref,
    request: aim.request,
    info: aim.info ?? pageInfo,
  );

  Future<void> _guarded(Future<void> Function() play) async {
    final doubt = aim.doubt;
    if (doubt != null && !await actions.askBeforePlaying(doubt)) return;
    await play();
  }

  Future<void> play(UnitDto unit) =>
      _guarded(() => actions.play(unit, source: aim.playing));

  Future<void> playPlan() =>
      _guarded(() => actions.playPlan(aim.plan, source: aim.playing));

  Future<void> toggleOrder() async {
    await ref
        .read(libraryGatewayProvider)
        .setUnitOrder(
          aim.request.kind,
          aim.request.reference,
          aim.descending ? UnitOrderDto.asc : UnitOrderDto.desc,
        );
    ref.invalidate(unitOrderProvider(aim.request));
  }

  Future<void> pickSource() async {
    final kind = aim.request.kind;
    final statuses = ref.read(sourceStatusProvider).value ?? const [];
    final chosen = await showSourceSheet(
      context,
      kind: kind,
      links: aim.pickable,
      current: aim.current,
      names: sourceNamesOf(statuses, kind),
    );
    if (chosen != null) onSource(chosen);
  }

  Future<void> fixMatch() async {
    final changed = await actions.fixMatch(
      currentSource: aim.wrongSource,
      hasManualChoice: aim.manual,
    );
    if (!changed) return;
    onSource(null);
    ref.invalidate(unitsProvider);
  }

  List<TitleMenuItem> menu() {
    final kind = aim.request.kind;
    final anime = kind == MediaKindDto.anime;
    final units = aim.units.value?.units ?? const <UnitDto>[];
    final info = aim.info;
    final download = info == null
        ? null
        : detailDownload(context, ref, aim.request, info);
    final relations = aim.view?.catalog?.detail.relations ?? const [];
    final other = adaptationOf(
      relations,
      anime ? MediaKindDto.manga : MediaKindDto.anime,
    );
    final novel = kind == MediaKindDto.novel ? null : novelOf(relations);
    return [
      if (aim.pickable.length > 1) (label: 'Ganti sumber', onTap: pickSource),
      if (info != null) (label: 'Bukan ini?', onTap: fixMatch),
      if (download != null && units.isNotEmpty)
        (label: 'Unduh episode', onTap: () => download(units)),
      if (other != null)
        (
          label: anime ? 'Baca komiknya' : 'Tonton animenya',
          onTap: () => actions.openSummary(other),
        ),
      if (novel != null)
        (label: 'Baca novelnya', onTap: () => actions.openSummary(novel)),
    ];
  }
}
