import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/destinations.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../src/rust/dto/settings.dart';
import '../../../widgets/cover_image.dart';
import '../../../widgets/glass_surface.dart';
import 'preview_covers.dart';

class HomeStageRow extends ConsumerWidget {
  const HomeStageRow({
    super.key,
    required this.focus,
    required this.name,
    required this.poster,
    required this.gap,
    required this.side,
    required this.roomy,
  });

  final HomeFocusDto focus;
  final String name;
  final double poster;
  final double gap;
  final double side;
  final bool roomy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ShadTheme.of(context).colorScheme;
    final cards = ref.watch(previewCardsProvider(focus)).value ?? const [];
    final shape = BorderRadius.circular(roomy ? 16 : 12);
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(right: side),
          child: SizedBox(
            height: roomy ? 60 : 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: words(
                      roomy ? 20 : 15,
                      roomy ? 28 : 20,
                      weight: 600,
                      color: scheme.primary,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: roomy ? 16 : 12,
                    vertical: roomy ? 6 : 2,
                  ),
                  decoration: ShapeDecoration(
                    color: scheme.primary,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Lihat semua',
                    style: words(
                      roomy ? 13 : 11,
                      roomy ? 20 : 16,
                      weight: 600,
                      color: scheme.primaryForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: poster * 1.5,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: previewCoverCount,
            separatorBuilder: (_, _) => SizedBox(width: gap),
            itemBuilder: (context, index) => ClipRRect(
              borderRadius: shape,
              child: SizedBox(
                width: poster,
                child: CoverImage(
                  url: index < cards.length ? cards[index].cover : null,
                  placeholder: ColoredBox(
                    color: index.isEven ? scheme.secondary : scheme.highest,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class MiniDock extends StatelessWidget {
  const MiniDock({super.key, required this.roomy});

  final bool roomy;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return GlassSurface(
      radius: BorderRadius.circular(Radii.chip),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            for (final (index, one) in appDestinations.indexed)
              Container(
                width: roomy ? 52 : 38,
                height: roomy ? 38 : 30,
                decoration: ShapeDecoration(
                  color: index == 0 ? scheme.primary : null,
                  shape: const StadiumBorder(),
                ),
                child: Icon(
                  index == 0 ? one.iconOn : one.icon,
                  size: roomy ? 21 : 17,
                  color: index == 0
                      ? scheme.primaryForeground
                      : scheme.foreground,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
