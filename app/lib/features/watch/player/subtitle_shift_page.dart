import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';

const shiftStep = Duration(milliseconds: 500);
const longestShift = Duration(seconds: 30);

String shiftLabel(Duration shift) {
  if (shift == Duration.zero) return 'Pas';
  final seconds = (shift.inMilliseconds.abs() / 1000)
      .toStringAsFixed(1)
      .replaceAll('.', ',');
  return shift.isNegative
      ? 'Lebih cepat $seconds dtk'
      : 'Lebih lambat $seconds dtk';
}

Duration shiftedBy(Duration shift, Duration step) {
  final next = shift + step;
  if (next > longestShift) return longestShift;
  return next < -longestShift ? -longestShift : next;
}

class SubtitleShiftPage extends StatelessWidget {
  const SubtitleShiftPage({super.key, required this.shift});

  final ValueNotifier<Duration> shift;

  Widget _step(String key, String label, Duration step) => Expanded(
    child: ShadButton.outline(
      key: Key(key),
      onPressed: () => shift.value = shiftedBy(shift.value, step),
      child: Text(label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return ValueListenableBuilder<Duration>(
      valueListenable: shift,
      builder: (context, value, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.md,
        children: [
          Text(
            shiftLabel(value),
            key: const Key('subtitle-shift-value'),
            textAlign: TextAlign.center,
            style: theme.textTheme.sectionTitle,
          ),
          Row(
            spacing: Spacing.sm,
            children: [
              _step('subtitle-sooner', '− 0,5 dtk', -shiftStep),
              _step('subtitle-later', '+ 0,5 dtk', shiftStep),
            ],
          ),
          ShadButton.ghost(
            key: const Key('subtitle-in-sync'),
            onPressed: () => shift.value = Duration.zero,
            child: const Text('Kembalikan ke pas'),
          ),
        ],
      ),
    );
  }
}
