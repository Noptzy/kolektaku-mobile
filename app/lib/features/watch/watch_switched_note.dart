import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';

class SwitchedNote extends StatelessWidget {
  const SwitchedNote({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Container(
      key: const Key('switched-notice'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Diputar dari sumber lain',
            style: words(15, 20, weight: 500, color: scheme.foreground),
          ),
          Text(
            'Sumber sebelumnya sedang bermasalah.',
            style: words(13, 18, color: scheme.mutedForeground),
          ),
        ],
      ),
    );
  }
}
