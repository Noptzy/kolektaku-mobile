import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/title_picture.dart';
import 'hero_item.dart';
import 'hero_pictures.dart';

const _drift = 0.18;

class HeroPage extends StatelessWidget {
  const HeroPage({
    super.key,
    required this.item,
    required this.pages,
    required this.page,
    required this.wide,
    required this.onTap,
  });

  final HeroItem item;
  final PageController pages;
  final int page;
  final bool wide;
  final VoidCallback onTap;

  double _shift() {
    if (!pages.hasClients || !pages.position.haveDimensions) return 0;
    return ((pages.page ?? page.toDouble()) - page).clamp(-1.0, 1.0) * _drift;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: item.card.title,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: pages,
          builder: (context, child) => FractionalTranslation(
            translation: Offset(_shift(), 0),
            child: child,
          ),
          child: _HeroPicture(item: item, wide: wide),
        ),
      ),
    ),
  );
}

class _HeroPicture extends ConsumerWidget {
  const _HeroPicture({required this.item, required this.wide});

  final HeroItem item;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pictures = heroPictures(ref, item, wide: wide);
    return TitlePicture(
      wide: wide,
      coverBeside: true,
      coverUrl: pictures.cover,
      wideUrl: pictures.wide,
      waiting: pictures.waiting,
    );
  }
}
