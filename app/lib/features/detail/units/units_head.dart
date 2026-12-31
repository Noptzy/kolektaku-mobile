import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/number_text.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/shelf.dart';
import '../../../widgets/text_action.dart';
import 'jump_field.dart';

class UnitsHead extends StatelessWidget {
  const UnitsHead({
    super.key,
    required this.count,
    required this.unit,
    required this.sides,
    required this.descending,
    required this.onToggleOrder,
    required this.wrong,
    required this.onTyping,
    this.onJump,
  });

  final int count;
  final String unit;
  final EdgeInsets sides;
  final bool descending;
  final VoidCallback onToggleOrder;
  final bool wrong;
  final VoidCallback onTyping;
  final ValueChanged<double?>? onJump;

  @override
  Widget build(BuildContext context) {
    final jump = onJump;
    return Padding(
      padding: sides.copyWith(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ShelfHead(
            title: '${groupedNumber(count)} $unit',
            tools: [
              if (jump != null)
                JumpField(
                  key: const Key('episode-jump'),
                  label: 'Cari nomor $unit',
                  shape: BorderRadius.circular(22),
                  wrong: wrong,
                  onChanged: onTyping,
                  onJump: jump,
                ),
              TextAction(
                key: const Key('episode-order'),
                label: descending ? 'Terbaru dulu' : 'Terlama dulu',
                inset: 16,
                onTap: onToggleOrder,
              ),
            ],
          ),
          if (wrong)
            Text(
              'Nomor itu tidak ada di daftar.',
              style: words(
                12,
                16,
                weight: 500,
                color: ShadTheme.of(context).colorScheme.destructive,
              ),
            ),
        ],
      ),
    );
  }
}
