import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/library.dart';
import '../../widgets/media_card.dart' show dimmedOpacity;
import '../../widgets/pressable.dart';
import '../../widgets/touch_feel.dart';
import '../../widgets/wide_art.dart' show wideAspect;
import '../home/resume_labels.dart';
import '../home/resume_picture.dart';

const _artWidth = 136.0;
const _inset = 8.0;
const _titleLine = 20.0;
const _detailLine = 18.0;
const _artCorners = BorderRadius.all(Radius.circular(20));

double historyTileHeight(TextScaler scaler) {
  final words = scaler.scale(_titleLine) + 2 * scaler.scale(_detailLine) + 2;
  return math.max(_artWidth / wideAspect, words.ceilToDouble()) + 2 * _inset;
}

class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.progress,
    required this.corners,
    required this.onTap,
    required this.onRemove,
    this.dimmed = false,
  });

  final ProgressDto progress;
  final BorderRadius corners;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final bool dimmed;

  Widget _words(ShadColorScheme scheme) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 2,
    children: [
      Text(
        progress.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: words(
          15,
          _titleLine,
          weight: 500,
          spacing: 0.15,
          color: scheme.foreground,
        ),
      ),
      Text(
        resumeDetail(progress),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: words(13, _detailLine, color: scheme.mutedForeground),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return TouchFeel(
      onTap: onTap,
      builder: (context, {required pressed, required hovered}) => Container(
        padding: const EdgeInsets.fromLTRB(_inset, _inset, 4, _inset),
        decoration: BoxDecoration(
          color: pressed || hovered ? scheme.secondary : scheme.card,
          borderRadius: corners,
        ),
        child: Row(
          children: [
            Expanded(
              child: Opacity(
                opacity: dimmed ? dimmedOpacity : 1,
                child: Row(
                  spacing: 14,
                  children: [
                    SizedBox(
                      width: _artWidth,
                      child: ResumePicture(
                        progress: progress,
                        corners: _artCorners,
                        small: true,
                      ),
                    ),
                    Expanded(child: _words(scheme)),
                  ],
                ),
              ),
            ),
            Pressable(
              key: const Key('remove-history'),
              onTap: onRemove,
              label: 'Hapus ${progress.title} dari riwayat',
              child: SizedBox.square(
                dimension: Sizes.touchTarget,
                child: Icon(
                  AppIcons.delete,
                  size: 24,
                  color: scheme.mutedForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
