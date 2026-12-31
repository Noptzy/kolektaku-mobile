import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/cover_image.dart';
import '../../../widgets/score_badge.dart';
import '../episode_info_map.dart';

const episodeStillWidth = 124.0;
const _bareSize = 48.0;
const _ground = Color(0xB80C0C0E);
const _ink = Color(0xFFFFFFFF);

class EpisodeStill extends StatelessWidget {
  const EpisodeStill({
    super.key,
    required this.number,
    required this.url,
    required this.score,
    required this.done,
  });

  final double number;
  final String? url;
  final double? score;
  final bool done;

  Widget _number(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            numberBadge(number),
            maxLines: 1,
            style: theme.textTheme.sectionTitle.copyWith(
              color: theme.colorScheme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final value = score;
    final bare = url == null || url!.isEmpty;
    if (bare) {
      return SizedBox.square(
        dimension: _bareSize,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.highest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: _number(context),
        ),
      );
    }
    return SizedBox(
      width: episodeStillWidth,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ColoredBox(
            color: scheme.secondary,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CoverImage(url: url, placeholder: _number(context)),
                if (done) const ColoredBox(color: Color(0x80000000)),
                if (value != null && value > 0)
                  Positioned(left: 4, bottom: 4, child: _score(value)),
                if (done) Positioned(top: 4, right: 4, child: _tick(scheme)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _score(double value) => Semantics(
    label: 'Skor ${scoreText(value)}',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: _ground,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        scoreText(value),
        style: words(12, 16, weight: 500, even: true, color: _ink),
      ),
    ),
  );

  Widget _tick(ShadColorScheme scheme) => Semantics(
    label: 'Sudah ditonton',
    child: Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
      child: Icon(AppIcons.check, size: 16, color: scheme.primaryForeground),
    ),
  );
}
