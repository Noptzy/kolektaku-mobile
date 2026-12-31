import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/screen_room.dart';
import '../touch_feel.dart';

const _phoneInset = 10.0;
const _turn = Duration(milliseconds: 200);

typedef MoreTitles = ({bool open, int count, VoidCallback onTap});

class TimeLabel extends StatelessWidget {
  const TimeLabel({
    super.key,
    required this.title,
    required this.note,
    this.more,
  });

  final String title;
  final String note;
  final MoreTitles? more;

  static double phoneHeight(TextScaler scaler) =>
      math.max(scaler.scale(24), scaler.scale(20)).ceilToDouble() +
      _phoneInset * 2;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final room = ScreenRoom.of(context);
    final name = Semantics(
      header: true,
      child: Text(
        title,
        maxLines: 1,
        style: words(
          room.wide ? 20 : 18,
          room.wide ? 26 : 24,
          weight: 650,
          even: true,
          color: scheme.foreground,
        ),
      ),
    );
    final date = Text(
      note,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: words(room.wide ? 15 : 14, 20, color: scheme.mutedForeground),
    );
    final toggle = more;
    if (room.wide) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          name,
          const SizedBox(height: 4),
          date,
          if (toggle != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _MoreButton(more: toggle),
            ),
        ],
      );
    }
    return Container(
      height: phoneHeight(MediaQuery.textScalerOf(context)),
      color: scheme.background,
      padding: room.sides,
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 8,
              children: [
                name,
                Flexible(child: date),
              ],
            ),
          ),
          if (toggle != null) ...[
            const SizedBox(width: 8),
            _MoreButton(more: toggle),
          ],
        ],
      ),
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.more});

  final MoreTitles more;

  @override
  Widget build(BuildContext context) {
    final color = ShadTheme.of(context).colorScheme.foreground;
    final wide = ScreenRoom.of(context).wide;
    return Semantics(
      expanded: more.open,
      child: TouchFeel(
        onTap: more.onTap,
        builder: (context, {required pressed, required hovered}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Text(
                more.open ? 'Ringkas' : 'Semua (${more.count})',
                style: words(wide ? 15 : 14, 20, weight: 600, color: color),
              ),
              AnimatedRotation(
                turns: more.open ? -0.25 : 0.25,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : _turn,
                child: Icon(AppIcons.right, size: 18, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
