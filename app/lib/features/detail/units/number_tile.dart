import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/touch_feel.dart';
import '../episode_info_map.dart';

class TileGrid extends SliverGridDelegate {
  const TileGrid({
    required this.least,
    required this.gap,
    required this.height,
  });

  final double least;
  final double gap;
  final double height;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final room = constraints.crossAxisExtent;
    final columns = max(1, ((room + gap) / (least + gap)).floor());
    final width = (room - gap * (columns - 1)) / columns;
    return SliverGridRegularTileLayout(
      crossAxisCount: columns,
      mainAxisStride: height + gap,
      crossAxisStride: width + gap,
      childMainAxisExtent: height,
      childCrossAxisExtent: width,
      reverseCrossAxis: false,
    );
  }

  @override
  bool shouldRelayout(TileGrid old) =>
      old.least != least || old.gap != gap || old.height != height;
}

class NumberTile extends StatelessWidget {
  const NumberTile({
    super.key,
    required this.number,
    required this.done,
    required this.current,
    required this.onTap,
  });

  final double number;
  final bool done;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final said = numberBadge(number);
    return TouchFeel(
      onTap: onTap,
      label: 'Episode $said${done ? ', sudah ditonton' : ''}',
      builder: (context, {required pressed, required hovered}) => AnimatedScale(
        scale: pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 160),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: current
                ? scheme.primaryContainer
                : hovered
                ? scheme.highest
                : scheme.secondary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      said,
                      style: words(
                        16,
                        24,
                        weight: 650,
                        even: true,
                        color: current
                            ? scheme.onPrimaryContainer
                            : done
                            ? scheme.mutedForeground
                            : scheme.foreground,
                      ),
                    ),
                  ),
                ),
              ),
              if (done)
                Positioned(
                  top: 5,
                  right: 5,
                  child: Icon(AppIcons.check, size: 14, color: scheme.primary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
