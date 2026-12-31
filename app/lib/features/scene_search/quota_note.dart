import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import 'scene_format.dart';

class QuotaNote extends StatelessWidget {
  const QuotaNote({super.key, required this.left, this.padded = true});

  final int? left;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final remaining = left;
    if (remaining == null) return const SizedBox.shrink();
    final label = Text(
      quotaLabel(remaining),
      style: ShadTheme.of(context).textTheme.muted,
    );
    if (!padded) return label;
    return Padding(
      padding:
          ScreenRoom.of(context).sides +
          const EdgeInsets.symmetric(vertical: Spacing.lg),
      child: label,
    );
  }
}
