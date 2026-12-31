import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/kolektaku_tokens.dart';
import 'pressable.dart';

const _slack = 8.0;
const _share = 0.8;
const _asleep = 0.38;
const rowArrowSize = Size(40, 36);

@immutable
class RowReach {
  const RowReach({this.back = false, this.ahead = false});

  factory RowReach.of(ScrollMetrics metrics) {
    if (metrics.maxScrollExtent <= _slack) return const RowReach();
    return RowReach(
      back: metrics.pixels >= _slack,
      ahead: metrics.pixels <= metrics.maxScrollExtent - _slack,
    );
  }

  final bool back;
  final bool ahead;

  bool get needed => back || ahead;

  @override
  bool operator ==(Object other) =>
      other is RowReach && other.back == back && other.ahead == ahead;

  @override
  int get hashCode => Object.hash(back, ahead);
}

ScrollMetrics? rowMetricsOf(Notification notice) => switch (notice) {
  ScrollMetricsNotification(:final metrics) => metrics,
  ScrollUpdateNotification(:final metrics) => metrics,
  _ => null,
};

class RowArrows extends StatelessWidget {
  const RowArrows({
    super.key,
    required this.title,
    required this.reach,
    required this.controller,
  });

  final String title;
  final RowReach reach;
  final ScrollController controller;

  void _move(BuildContext context, int side) {
    final position = controller.position;
    final target =
        (position.pixels + side * position.viewportDimension * _share).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpTo(target);
      return;
    }
    controller.animateTo(
      target,
      duration: Motion.regular,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!reach.needed) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Spacing.xs,
      children: [
        _Arrow(
          icon: AppIcons.left,
          label: '$title: geser ke kiri',
          onTap: reach.back ? () => _move(context, -1) : null,
        ),
        _Arrow(
          icon: AppIcons.right,
          label: '$title: geser ke kanan',
          onTap: reach.ahead ? () => _move(context, 1) : null,
        ),
      ],
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      label: label,
      child: Opacity(
        opacity: onTap == null ? _asleep : 1,
        child: Container(
          width: rowArrowSize.width,
          height: rowArrowSize.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.secondary,
            borderRadius: Radii.chipShape,
          ),
          child: Icon(icon, size: 24, color: scheme.foreground),
        ),
      ),
    );
  }
}
