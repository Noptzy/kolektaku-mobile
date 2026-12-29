import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../watch/quick/quick_source.dart';
import 'detail_providers.dart';
import 'detail_request.dart';

typedef ShownUnits = ({AsyncValue<UnitsDto> units, bool checking});

ShownUnits shownUnits(AsyncValue<UnitsDto> fresh, UnitsDto? stored) {
  if (fresh.hasValue || stored == null || !fresh.isLoading) {
    return (units: fresh, checking: false);
  }
  return (units: AsyncValue.data(stored), checking: true);
}

typedef DetailUnits = ({
  AsyncValue<UnitsDto> units,
  bool checking,
  bool onQuick,
});

DetailUnits watchUnits(
  WidgetRef ref,
  DetailRequest request,
  DetailViewDto view,
  String? source,
) {
  final quick = ref.watch(quickAnimeProvider)
      ? quickUnitsOf(view, request.kind)
      : null;
  final byDefault = source == null && !hasManualSource(view);
  if (quick != null && (source == quickSource || byDefault)) {
    return (units: AsyncValue.data(quick), checking: false, onQuick: true);
  }
  if (view.catalog?.matching ?? false) {
    return (units: const AsyncValue.loading(), checking: false, onQuick: false);
  }
  final args = (request: request, source: source);
  final shown = shownUnits(
    ref.watch(unitsProvider(args)),
    ref.watch(storedUnitsProvider(args)).value,
  );
  return (units: shown.units, checking: shown.checking, onQuick: false);
}

List<SourceLinkDto> pickableLinks(
  WidgetRef ref,
  DetailViewDto view,
  MediaKindDto kind,
) {
  final quick = ref.watch(quickAnimeProvider) ? quickUnitsOf(view, kind) : null;
  return [
    if (quick != null) quickLink(quick.units.length),
    ...?view.catalog?.sources,
  ];
}

class UnitsCheckingNote extends StatelessWidget {
  const UnitsCheckingNote({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.screenGutter,
        vertical: Spacing.xs,
      ),
      child: Text(
        'Memeriksa episode baru…',
        key: const Key('units-checking'),
        style: theme.textTheme.muted,
      ),
    );
  }
}
