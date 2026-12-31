import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';

const menuRowHeight = 40.0;
const _padding = 6.0;

typedef MenuChoice<T> = ({T value, String label, bool chosen});

class MenuPanel<T> extends StatelessWidget {
  const MenuPanel({
    super.key,
    required this.label,
    required this.choices,
    required this.leastWidth,
  });

  final String label;
  final List<MenuChoice<T>> choices;
  final double leastWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      label: label,
      container: true,
      child: Container(
        constraints: BoxConstraints(minWidth: leastWidth),
        decoration: BoxDecoration(
          color: scheme.secondary,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: scheme.border, spreadRadius: 1),
            const BoxShadow(
              color: Color(0x66000000),
              blurRadius: 32,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(_padding),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, choice) in choices.indexed)
                  _MenuRow(
                    label: choice.label,
                    chosen: choice.chosen,
                    first:
                        choice.chosen ||
                        index == 0 && !choices.any((one) => one.chosen),
                    onTap: () => Navigator.of(context).pop(choice.value),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatefulWidget {
  const _MenuRow({
    required this.label,
    required this.chosen,
    required this.first,
    required this.onTap,
  });

  final String label;
  final bool chosen;
  final bool first;
  final VoidCallback onTap;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  bool _lit = false;

  void _light(bool value) => setState(() => _lit = value);

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: widget.chosen,
      child: FocusableActionDetector(
        autofocus: widget.first,
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: _light,
        onShowFocusHighlight: _light,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.onTap(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: menuRowHeight),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: widget.chosen
                  ? scheme.primaryContainer
                  : _lit
                  ? scheme.highest
                  : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              widget.label,
              maxLines: 1,
              style: words(
                15,
                20,
                weight: 550,
                even: true,
                color: widget.chosen
                    ? scheme.onPrimaryContainer
                    : scheme.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
