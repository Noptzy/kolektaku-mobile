import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/title_kind.dart';
import '../../../data/providers/art_providers.dart';
import '../../../src/rust/dto/art.dart';
import '../../../widgets/balanced_text.dart';
import '../../../widgets/score_badge.dart';
import '../../../widgets/title_logo.dart';
import 'hero_item.dart';

const _roomyWidth = 1240.0;

class HeroWords extends ConsumerWidget {
  const HeroWords({
    super.key,
    required this.item,
    required this.wide,
    this.story,
  });

  final HeroItem item;
  final bool wide;
  final String? story;

  TextStyle _titleStyle(BuildContext context) {
    final text = ShadTheme.of(context).textTheme;
    if (!wide) return text.heroTitle;
    return MediaQuery.sizeOf(context).width >= _roomyWidth
        ? text.heroTitleWide
        : words(38, 42, weight: 800, spacing: -1);
  }

  Widget _title(BuildContext context) => BalancedText(
    item.card.title,
    key: const Key('hero-title'),
    maxLines: 3,
    style: _titleStyle(context)
        .copyWith(color: ShadTheme.of(context).colorScheme.foreground),
  );

  Widget _logo(BuildContext context, TitleLogoDto logo) => Padding(
    padding: EdgeInsets.fromLTRB(0, wide ? 6 : 4, 0, wide ? 8 : 4),
    child: TitleLogo(
      title: item.card.title,
      url: logo.url,
      ratio: logo.ratio,
      scale: wide ? LogoScale.wideHero : LogoScale.face,
      fallback: _title(context),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    final art = item.hasArt
        ? ref.watch(titleArtProvider(item.card.reference))
        : const AsyncData(noArt);
    final logo = art.value?.logo;
    final waiting = art.isLoading && !art.hasValue;
    final plot = story;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: wide ? 10 : 6,
      children: [
        Text(
          item.place,
          key: const Key('hero-place'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.label.copyWith(color: scheme.primary),
        ),
        if (logo == null)
          Opacity(opacity: waiting ? 0 : 1, child: _title(context))
        else
          _logo(context, logo),
        if (logo != null && item.kind == TitleKind.anime)
          Text(
            item.card.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium.copyWith(
              color: scheme.foreground,
            ),
          ),
        HeroFacts(item: item, size: wide ? 15 : 14),
        if (wide && plot != null && plot.isNotEmpty)
          Text(
            plot,
            key: const Key('hero-story'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: words(15, 22, color: scheme.mutedForeground),
          ),
      ],
    );
  }
}

class HeroFacts extends StatelessWidget {
  const HeroFacts({super.key, required this.item, required this.size});

  final HeroItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final score = item.card.score;
    return Wrap(
      spacing: 10,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (score != null && score > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(AppIcons.star, size: 16, color: scheme.score),
              Text(
                scoreText(score),
                style: words(
                  size,
                  20,
                  weight: 500,
                  even: true,
                  color: scheme.foreground,
                ),
              ),
            ],
          ),
        if (item.facts.isNotEmpty)
          Text(
            item.facts,
            style: words(size, 20, color: scheme.mutedForeground),
          ),
      ],
    );
  }
}
