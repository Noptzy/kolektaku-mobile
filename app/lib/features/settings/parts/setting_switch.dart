import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../setting_id.dart';
import 'setting_frame.dart';

const _size = Size(52, 32);
const _slide = Duration(milliseconds: 300);

class SettingToggle extends StatelessWidget {
  const SettingToggle({
    super.key,
    required this.id,
    required this.value,
    required this.onChanged,
    this.title,
    this.hint,
    this.asleep = false,
  });

  final SettingId? id;
  final String? title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? hint;
  final bool asleep;

  @override
  Widget build(BuildContext context) => SettingFrame(
    key: id == null ? null : Key('setting-${id!.name}'),
    id: id,
    title: title ?? id!.title,
    hint: hint,
    asleep: asleep,
    toggled: value,
    onTap: () => onChanged(!value),
    control: SwitchFace(on: value),
  );
}

class SwitchFace extends StatelessWidget {
  const SwitchFace({super.key, required this.on, this.onPick = false});

  final bool on;
  final bool onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final full = onPick ? scheme.onPick : scheme.primary;
    final dot = onPick ? scheme.pick : scheme.primaryForeground;
    final edge = onPick ? scheme.onPick : scheme.outline;
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox.fromSize(
      size: _size,
      child: AnimatedContainer(
        duration: Motion.regular,
        decoration: ShapeDecoration(
          color: on
              ? full
              : (onPick ? const Color(0x00000000) : scheme.highest),
          shape: StadiumBorder(
            side: BorderSide(color: on ? full : edge, width: 2),
          ),
        ),
        child: AnimatedAlign(
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          duration: still ? Duration.zero : _slide,
          curve: Motion.out,
          child: SizedBox.square(
            dimension: _size.height,
            child: Center(
              child: AnimatedContainer(
                duration: still ? Duration.zero : _slide,
                curve: Motion.out,
                width: on ? 24 : 16,
                height: on ? 24 : 16,
                decoration: BoxDecoration(
                  color: on ? dot : edge,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
