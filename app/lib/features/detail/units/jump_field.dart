import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';

const unitToolHeight = 44.0;
const _mostDigits = 6;
const _shape = BorderRadius.horizontal(
  left: Radius.circular(8),
  right: Radius.circular(22),
);

class JumpField extends StatefulWidget {
  const JumpField({
    super.key,
    required this.label,
    required this.wrong,
    required this.onJump,
    required this.onChanged,
    this.shape = _shape,
  });

  final String label;
  final bool wrong;
  final ValueChanged<double?> onJump;
  final VoidCallback onChanged;
  final BorderRadius shape;

  @override
  State<JumpField> createState() => _JumpFieldState();
}

class _JumpFieldState extends State<JumpField> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _go() =>
      widget.onJump(double.tryParse(_text.text.trim().replaceAll(',', '.')));

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final style = words(
      15,
      20,
      weight: 600,
      even: true,
      color: scheme.foreground,
    );
    return Semantics(
      label: widget.label,
      child: Container(
        width: 84,
        height: unitToolHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.secondary,
          borderRadius: widget.shape,
          border: widget.wrong
              ? Border.all(color: scheme.destructive, width: 2)
              : null,
        ),
        child: ShadInput(
          controller: _text,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: ShadDecoration.none,
          style: style,
          placeholder: Text(
            'Buka',
            style: style.copyWith(color: scheme.mutedForeground),
          ),
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.go,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
            LengthLimitingTextInputFormatter(_mostDigits),
          ],
          onChanged: (_) => widget.onChanged(),
          onSubmitted: (_) => _go(),
        ),
      ),
    );
  }
}
