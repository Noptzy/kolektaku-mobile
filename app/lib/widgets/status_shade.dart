import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/fine_gradient.dart';

const _fadeRoom = 20.0;
const _fullAfter = 56.0;
const _strength = 0.94;

class StatusShade extends StatefulWidget {
  const StatusShade({super.key, required this.child});

  final Widget child;

  @override
  State<StatusShade> createState() => _StatusShadeState();
}

class _StatusShadeState extends State<StatusShade> {
  final ValueNotifier<double> _strengthNow = ValueNotifier(0);

  @override
  void dispose() {
    _strengthNow.dispose();
    super.dispose();
  }

  bool _scrolled(ScrollNotification notice) {
    if (notice.depth == 0 && notice.metrics.axis == Axis.vertical) {
      _strengthNow.value = (notice.metrics.pixels / _fullAfter).clamp(0, 1);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    if (inset == 0) return widget.child;
    final ground = ShadTheme.of(context).colorScheme.background;
    final height = inset + _fadeRoom;
    return NotificationListener<ScrollNotification>(
      onNotification: _scrolled,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: height,
            child: IgnorePointer(
              child: ValueListenableBuilder(
                valueListenable: _strengthNow,
                builder: (context, strength, shade) =>
                    Opacity(opacity: strength, child: shade),
                child: DecoratedBox(
                  key: const Key('status-shade'),
                  decoration: BoxDecoration(
                    gradient: fineGradient(
                      [
                        (
                          inset * 0.7 / height,
                          ground.withValues(alpha: _strength),
                        ),
                        (1, ground.withValues(alpha: 0)),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
