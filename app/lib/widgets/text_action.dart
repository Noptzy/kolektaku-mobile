import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_text.dart';
import 'touch_feel.dart';

class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    required this.onTap,
    this.inset = 0,
  });

  final String label;
  final VoidCallback onTap;
  final double inset;

  @override
  Widget build(BuildContext context) => TouchFeel(
    onTap: onTap,
    builder: (context, {required pressed, required hovered}) => Padding(
      padding: EdgeInsets.symmetric(vertical: 10, horizontal: inset),
      child: Text(
        label,
        style: words(
          14,
          20,
          weight: 500,
          spacing: 0.1,
          color: ShadTheme.of(context).colorScheme.primary,
        ),
      ),
    ),
  );
}
