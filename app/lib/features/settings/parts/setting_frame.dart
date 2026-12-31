import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../core/theme/screen_room.dart';
import '../../../widgets/touch_feel.dart';
import '../setting_id.dart';
import 'fit_line.dart';
import 'setting_plate.dart';
import 'surface_in.dart';

const asleepOpacity = 0.38;
const _pressedScale = 0.99;

class SettingFrame extends StatelessWidget {
  const SettingFrame({
    super.key,
    required this.id,
    required this.title,
    this.control,
    this.below,
    this.hint,
    this.asleep = false,
    this.wraps = false,
    this.onTap,
    this.label,
    this.toggled,
  });

  final SettingId? id;
  final String title;
  final Widget? control;
  final Widget? below;
  final String? hint;
  final bool asleep;
  final bool wraps;
  final VoidCallback? onTap;
  final String? label;
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final tap = asleep ? null : onTap;
    if (onTap == null) {
      return SurfaceIn(
        still: wide,
        child: SettingPlate(id: id, lit: false, child: _body(wide)),
      );
    }
    return SurfaceIn(
      still: wide,
      child: Semantics(
        toggled: toggled,
        enabled: !asleep,
        child: TouchFeel(
          onTap: tap,
          label: label ?? title,
          builder: (context, {required pressed, required hovered}) =>
              AnimatedScale(
                scale: pressed ? _pressedScale : 1,
                duration: Motion.quick,
                curve: Motion.out,
                child: SettingPlate(
                  id: id,
                  lit: tap != null && hovered,
                  child: ExcludeSemantics(child: _body(wide)),
                ),
              ),
        ),
      ),
    );
  }

  Widget _body(bool wide) {
    final words = SettingWords(title: title, hint: hint, asleep: asleep);
    final own = control;
    final under = below;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: wide ? 11 : 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: wide ? 42 : 40),
        child: own != null
            ? FitLine(
                words: words,
                wraps: wraps,
                control: _Sleeping(asleep: asleep, child: own),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Spacing.md,
                children: [words, ?under],
              ),
      ),
    );
  }
}

class _Sleeping extends StatelessWidget {
  const _Sleeping({required this.asleep, required this.child});

  final bool asleep;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: asleep,
    child: AnimatedOpacity(
      opacity: asleep ? asleepOpacity : 1,
      duration: Motion.regular,
      child: child,
    ),
  );
}

class SettingWords extends StatelessWidget {
  const SettingWords({
    super.key,
    required this.title,
    this.hint,
    this.asleep = false,
  });

  final String title;
  final String? hint;
  final bool asleep;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final note = hint;
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        AnimatedOpacity(
          opacity: asleep ? asleepOpacity : 1,
          duration: Motion.regular,
          child: Text(
            title,
            style: words(
              16,
              24,
              weight: 500,
              spacing: 0.15,
            ).copyWith(color: scheme.foreground),
          ),
        ),
        if (note != null)
          Text(
            note,
            style: words(14, 20).copyWith(color: scheme.mutedForeground),
          ),
      ],
    );
  }
}
