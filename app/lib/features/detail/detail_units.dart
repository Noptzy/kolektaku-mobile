import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/sources.dart';

typedef ShownUnits = ({AsyncValue<UnitsDto> units, bool checking});

ShownUnits shownUnits(AsyncValue<UnitsDto> fresh, UnitsDto? stored) {
  if (fresh.hasValue || stored == null || !fresh.isLoading) {
    return (units: fresh, checking: false);
  }
  return (units: AsyncValue.data(stored), checking: true);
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
