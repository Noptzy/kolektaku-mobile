import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';
import '../../widgets/media_grid.dart';
import '../../widgets/media_rail.dart';
import '../../widgets/shelf.dart';
import '../offline/offline_titles.dart';
import 'collection_logic.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.text, this.tools = const []});

  final String text;
  final List<Widget> tools;

  @override
  Widget build(BuildContext context) => Padding(
    padding:
        ScreenRoom.of(context).sides +
        const EdgeInsets.only(bottom: Spacing.md),
    child: ShelfHead(title: text, tools: tools),
  );
}

class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: ScreenRoom.of(context).sides,
    child: Text(text, style: ShadTheme.of(context).textTheme.muted),
  );
}

class SavedGrid extends StatelessWidget {
  const SavedGrid({
    super.key,
    required this.items,
    required this.onOpen,
    required this.onHold,
    this.needsNetwork,
  });

  final List<FavoriteDto> items;
  final ValueChanged<FavoriteDto> onOpen;
  final ValueChanged<FavoriteDto> onHold;
  final bool Function(FavoriteDto item)? needsNetwork;

  @override
  Widget build(BuildContext context) {
    final cards = [for (final item in items) favoriteCard(item)];
    FavoriteDto itemOf(MediaCardDto card) =>
        items[cards.indexWhere((one) => identical(one, card))];
    bool away(MediaCardDto card) => needsNetwork?.call(itemOf(card)) ?? false;
    return SliverMainAxisGroup(
      slivers: [
        const SliverToBoxAdapter(child: SectionTitle(text: 'Disimpan')),
        MediaGridSliver(
          cards: cards,
          dimmedOf: away,
          tagOf: (card) => away(card) ? needsInternet : null,
          onTap: (card) => onOpen(itemOf(card)),
          onHold: (card) => onHold(itemOf(card)),
        ),
      ],
    );
  }
}

class DownloadedRail extends StatelessWidget {
  const DownloadedRail({
    super.key,
    required this.shelves,
    required this.onOpen,
    required this.onAll,
  });

  final List<OfflineShelf> shelves;
  final ValueChanged<OfflineShelf> onOpen;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final cards = [for (final shelf in shelves) downloadedCard(shelf)];
    return MediaRail(
      title: 'Unduhan',
      cards: cards,
      onAll: onAll,
      onTap: (card) =>
          onOpen(shelves[cards.indexWhere((one) => identical(one, card))]),
    );
  }
}
