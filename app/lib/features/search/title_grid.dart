import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/cat_loader.dart';
import '../../widgets/media_grid.dart';
import '../../widgets/shelf.dart';
import '../detail/detail_request.dart';
import '../films/film_cards.dart';
import 'found_title.dart';

const _waitHeight = 240.0;

String countTitle(int count, {required bool more, String name = 'judul'}) =>
    '$count${more ? '+' : ''} $name';

void openFound(BuildContext context, FoundTitle found) {
  final reference = found.card.reference;
  final film = filmRefOf(reference);
  final kind = found.kind.media;
  if (film != null) {
    context.push(Routes.film, extra: film);
  } else if (kind != null) {
    context.push(
      Routes.detail,
      extra: DetailRequest(kind: kind, reference: reference),
    );
  }
}

class TitleGrid extends StatelessWidget {
  const TitleGrid({
    super.key,
    required this.title,
    required this.titles,
    required this.onOpen,
  });

  final String title;
  final List<FoundTitle> titles;
  final ValueChanged<FoundTitle> onOpen;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: ScreenRoom.of(context).sides + _headGap,
          sliver: SliverToBoxAdapter(child: ShelfHead(title: title)),
        ),
        MediaGridSliver(
          cards: [for (final one in titles) one.card],
          onTap: (card) =>
              onOpen(titles.firstWhere((one) => identical(one.card, card))),
        ),
      ],
    );
  }
}

const _headGap = EdgeInsets.only(bottom: Spacing.md);

class SearchWait extends StatelessWidget {
  const SearchWait({super.key});

  @override
  Widget build(BuildContext context) => const SliverToBoxAdapter(
    child: SizedBox(
      height: _waitHeight,
      child: Center(child: CatLoader()),
    ),
  );
}
