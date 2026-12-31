import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/library.dart';
import '../../widgets/media_card.dart' show dimmedOpacity;
import '../../widgets/touch_feel.dart';
import '../../widgets/wide_art.dart' show wideAspect;
import 'resume_labels.dart';
import 'resume_picture.dart';

const _titleLine = 20.0;
const _detailLine = 18.0;
const _pressScale = 0.98;

double resumeTileHeight(double width, TextScaler scaler) {
  final lines = scaler.scale(_titleLine) + scaler.scale(_detailLine);
  return width / wideAspect + Spacing.sm + lines.ceilToDouble();
}

class ResumeTile extends StatelessWidget {
  const ResumeTile({
    super.key,
    required this.progress,
    required this.onTap,
    this.onHold,
    this.dimmed = false,
  });

  final ProgressDto progress;
  final VoidCallback onTap;
  final VoidCallback? onHold;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final detail = resumeDetail(progress);
    return TouchFeel(
      onTap: onTap,
      onHold: onHold,
      label: 'Lanjutkan ${progress.title}, $detail',
      builder: (context, {required pressed, required hovered}) =>
          ExcludeSemantics(
            child: Opacity(
              opacity: dimmed ? dimmedOpacity : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedScale(
                    scale: pressed ? _pressScale : 1,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : Motion.quick,
                    child: ResumePicture(progress: progress),
                  ),
                  const SizedBox(height: Spacing.sm),
                  _Line(
                    progress.title,
                    words(
                      15,
                      _titleLine,
                      weight: 500,
                      spacing: 0.15,
                      color: scheme.foreground,
                    ),
                  ),
                  _Line(
                    detail,
                    words(13, _detailLine, color: scheme.mutedForeground),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    ),
  );
}
