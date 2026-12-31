import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/kolektaku_text.dart';
import 'player_button.dart';
import 'tap_gesture_logic.dart';

const _fill = Color(0x99141418);
const _edgeShare = 0.08;

class SkipBurst {
  const SkipBurst({required this.zone, required this.seconds});

  final TapZone zone;
  final int seconds;
}

class SkipFeedback extends StatelessWidget {
  const SkipFeedback({super.key, required this.zone, required this.burst});

  final TapZone zone;
  final ValueListenable<SkipBurst?> burst;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final forward = zone == TapZone.forward;
      final edge = box.maxWidth * _edgeShare;
      return Padding(
        padding: EdgeInsets.only(
          left: forward ? 0 : edge,
          right: forward ? edge : 0,
        ),
        child: Align(
          alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
          child: ValueListenableBuilder<SkipBurst?>(
            valueListenable: burst,
            builder: (context, current, _) => _note(current),
          ),
        ),
      );
    },
  );

  Widget _note(SkipBurst? current) {
    final mine = current != null && current.zone == zone;
    final sign = zone == TapZone.forward ? '+' : '−';
    return AnimatedOpacity(
      opacity: mine ? 1 : 0,
      duration: const Duration(milliseconds: 150),
      child: AnimatedScale(
        scale: mine ? 1 : 0.8,
        duration: const Duration(milliseconds: 150),
        curve: const Cubic(0.05, 0.7, 0.1, 1),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const ShapeDecoration(
            color: _fill,
            shape: StadiumBorder(),
          ),
          child: Text(
            '$sign${mine ? current.seconds : 0} dtk',
            style: words(14, 20, weight: 500, color: playerWhite),
          ),
        ),
      ),
    );
  }
}
