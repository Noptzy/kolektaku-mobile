import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/cat_loader.dart' show catFaceAsset;
import '../../../widgets/cover_image.dart';
import 'stage_frame.dart';

const _testTime = Duration(milliseconds: 4500);

double alertShown(double at, double from, double to, double out, double gone) =>
    at < to
    ? Motion.out.transform(((at - from) / (to - from)).clamp(0, 1))
    : 1 - ((at - out) / (gone - out)).clamp(0.0, 1.0);

class NewsAlert extends StatelessWidget {
  const NewsAlert({
    super.key,
    required this.title,
    required this.body,
    required this.shown,
    this.cover,
  });

  final String title;
  final String body;
  final double shown;
  final String? cover;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final art = cover;
    return Opacity(
      opacity: shown,
      child: Transform.translate(
        offset: Offset(0, -24 * (1 - shown)),
        child: Transform.scale(
          scale: 0.95 + 0.05 * shown,
          child: StagePlate(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
            child: Row(
              spacing: Spacing.md,
              children: [
                if (art != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 32,
                      height: 46,
                      child: CoverImage(
                        url: art,
                        placeholder: ColoredBox(color: scheme.secondary),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 0, height: 46),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: words(13, 18, weight: 600),
                      ),
                      Text(
                        body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: words(13, 18, color: scheme.mutedForeground),
                      ),
                    ],
                  ),
                ),
                Image.asset(catFaceAsset, width: 26, height: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NewsTestAlert extends StatefulWidget {
  const NewsTestAlert({super.key});

  @override
  State<NewsTestAlert> createState() => _NewsTestAlertState();
}

class _NewsTestAlertState extends State<NewsTestAlert>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: _testTime,
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _run,
    builder: (context, _) => _run.isCompleted
        ? const SizedBox.shrink()
        : NewsAlert(
            title: 'Notifikasi berfungsi',
            body: 'Kabar episode baru akan muncul seperti ini.',
            shown: alertShown(_run.value, 0, 0.09, 0.92, 1),
          ),
  );
}
