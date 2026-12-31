import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/kolektaku_text.dart';
import '../../../../core/theme/screen_room.dart';
import '../../../../widgets/touch_feel.dart';

const _asleep = 0.45;
const _labelShare = 0.75;
const _chosenGlow = 0.16;
const _hoverGlow = 0.09;
const _quietInk = 0.78;

class PlayerMenuItem extends StatelessWidget {
  const PlayerMenuItem({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
    this.value,
    this.opens = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? icon;
  final String? value;
  final bool opens;

  Color? _plate(ShadColorScheme scheme, {required bool lit}) {
    if (!selected && !lit) return null;
    return scheme.foreground.withValues(
      alpha: selected ? _chosenGlow : _hoverGlow,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final wide = ScreenRoom.of(context).wide;
    return Semantics(
      selected: selected,
      child: Opacity(
        opacity: onTap == null ? _asleep : 1,
        child: TouchFeel(
          onTap: onTap,
          builder: (context, {required pressed, required hovered}) => Container(
            constraints: BoxConstraints(minHeight: wide ? 44 : 52),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _plate(scheme, lit: pressed || hovered),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  icon ?? AppIcons.check,
                  size: 20,
                  color: icon != null
                      ? scheme.mutedForeground
                      : selected
                      ? scheme.foreground
                      : const Color(0x00000000),
                ),
                Expanded(child: _words(scheme, wide ? 14 : 16)),
                if (opens)
                  Icon(AppIcons.right, size: 18, color: scheme.mutedForeground),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _words(ShadColorScheme scheme, double size) {
    final now = value;
    if (now == null) return _label(scheme, size);
    return LayoutBuilder(
      builder: (context, room) => Row(
        spacing: 12,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: room.maxWidth * _labelShare),
            child: _label(scheme, size),
          ),
          Expanded(
            child: Text(
              now,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: words(
                13,
                18,
                color: scheme.foreground.withValues(alpha: _quietInk),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(ShadColorScheme scheme, double size) => Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: words(size, 24, color: scheme.foreground),
  );
}

class PlayerMenuOptions<T> extends StatelessWidget {
  const PlayerMenuOptions({
    super.key,
    required this.options,
    required this.selected,
    required this.onPicked,
    this.footer = const [],
  });

  final List<(String, T)> options;
  final T selected;
  final ValueChanged<T> onPicked;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (label, value) in options)
        PlayerMenuItem(
          key: Key('option-$label'),
          label: label,
          selected: value == selected,
          onTap: () => onPicked(value),
        ),
      ...footer,
    ],
  );
}
