import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';

const _time = Duration(milliseconds: 340);
const _arrive = Interval(0.235, 1, curve: Motion.out);
const _shift = -8.0;
const _largestScale = 1.2;

TextScaler dockLabelScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _largestScale);

double dockLabelWidth(BuildContext context, String label) =>
    TextPainter.computeWidth(
      text: TextSpan(text: label, style: _style(null)),
      textDirection: TextDirection.ltr,
      textScaler: dockLabelScaler(context),
      maxLines: 1,
    ).ceilToDouble();

TextStyle _style(Color? color) =>
    words(14, 20, weight: 600, spacing: 0.1, color: color);

class DockLabel extends StatelessWidget {
  const DockLabel(this.text, {super.key, required this.arrives});

  final String text;
  final bool arrives;

  @override
  Widget build(BuildContext context) {
    final still = !arrives || MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: _time,
      curve: _arrive,
      builder: (context, shown, child) => Opacity(
        opacity: shown,
        child: Transform.translate(
          offset: Offset(_shift * (1 - shown), 0),
          child: child,
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        textScaler: dockLabelScaler(context),
        style: _style(ShadTheme.of(context).colorScheme.primaryForeground),
      ),
    );
  }
}
