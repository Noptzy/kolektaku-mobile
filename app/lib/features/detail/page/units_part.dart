import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/kolektaku_tokens.dart';
import '../../../core/theme/screen_room.dart';
import '../../watch/quick/quick_source.dart';
import '../detail_providers.dart';
import '../detail_units.dart';
import '../maybe_match_note.dart';
import '../release_note.dart';
import '../source_note.dart';
import '../units_sliver.dart';
import 'aimed_units.dart';
import 'unit_deeds.dart';

class UnitsPart extends ConsumerWidget {
  const UnitsPart({super.key, required this.aim, required this.deeds});

  final AimedUnits aim;
  final UnitDeeds deeds;

  void _retry(WidgetRef ref) => aim.view == null
      ? ref.invalidate(detailProvider(aim.request))
      : ref.invalidate(unitsProvider);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final request = aim.request;
    final doubt = aim.doubt;
    final loaded = aim.units.value;
    final sides = ScreenRoom.of(context).sides;
    return SliverMainAxisGroup(
      slivers: [
        if (doubt != null)
          SliverToBoxAdapter(
            child: MaybeMatchNote(
              link: doubt,
              onYes: () => deeds.actions.confirmMatch(doubt),
              onNo: deeds.fixMatch,
            ),
          ),
        UnitsSliver(
          key: ValueKey(request),
          units: aim.units,
          view: aim.view,
          kind: request.kind,
          progress: ref.watch(unitProgressProvider(request)).value ?? const {},
          descending: aim.descending,
          focus: aim.last?.unitNumber,
          onToggleOrder: deeds.toggleOrder,
          onRetry: () => _retry(ref),
          onPlay: deeds.play,
          onWrong: aim.view == null ? null : deeds.fixMatch,
          unreleased: isUnreleased(aim.info?.status),
          releaseLabel: releaseDateLabel(aim.info?.startDate),
          sides: sides,
        ),
        if (aim.checking) const SliverToBoxAdapter(child: UnitsCheckingNote()),
        SliverToBoxAdapter(
          child: SourceNote(
            kind: request.kind,
            source: loaded?.source,
            loaded: loaded?.units.length,
            expected: loaded?.source == quickSource
                ? null
                : aim.info?.unitCount,
            canSwitch: aim.pickable.length > 1,
            sides: sides.copyWith(top: Spacing.md),
          ),
        ),
      ],
    );
  }
}
