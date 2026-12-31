import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _button = 48.0;

class ReaderButton extends StatelessWidget {
  const ReaderButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: ShadIconButton.ghost(
      width: _button,
      height: _button,
      foregroundColor: ShadTheme.of(context).colorScheme.foreground,
      decoration: ShadDecoration(
        border: ShadBorder(radius: BorderRadius.circular(_button / 2)),
      ),
      icon: Icon(icon, size: 24),
      onPressed: onTap,
    ),
  );
}
