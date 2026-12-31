import 'package:flutter/widgets.dart';

const _tries = 7;

double balancedWidth(TextPainter painter, double room) {
  painter.layout(maxWidth: room);
  final lines = painter.computeLineMetrics().length;
  if (lines < 2) return room;
  var least = room / lines * 0.8;
  var most = room;
  for (var step = 0; step < _tries; step++) {
    final middle = (least + most) / 2;
    painter.layout(maxWidth: middle);
    if (painter.computeLineMetrics().length > lines) {
      least = middle;
    } else {
      most = middle;
    }
  }
  return most.ceilToDouble().clamp(0, room);
}

class BalancedText extends StatelessWidget {
  const BalancedText(
    this.text, {
    super.key,
    required this.style,
    this.maxLines,
  });

  final String text;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: maxLines,
      );
      final width = balancedWidth(painter, box.maxWidth);
      painter.dispose();
      return Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: width,
          child: Text(
            text,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: style,
          ),
        ),
      );
    },
  );
}
