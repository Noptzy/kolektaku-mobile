import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';
import '../../widgets/media_grid.dart';
import '../../widgets/media_rail.dart';
import '../../widgets/skeleton.dart';
import '../home/resume_card.dart';
import 'collection_logic.dart';
import 'history_panel.dart';
import '../offline/offline_titles.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.text, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        Spacing.xl,
        Spacing.screenGutter,
        Spacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: ShadTheme.of(context).textTheme.sectionTitle,
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.text, this.inset = true});

  final String text;
  final bool inset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: inset ? Spacing.screenGutter : 0,
      ),
      child: Text(text, style: ShadTheme.of(context).textTheme.muted),
    );
  }
}

class SectionLoading extends StatelessWidget {
  const SectionLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: Spacing.screenGutter),
      child: Skeleton(height: 96, radius: Radii.card),
    );
  }
}

List<Widget> continueSection(
  TitleKind? kind,
  List<ProgressDto> items,
  ValueChanged<ProgressDto> onOpen, {
  bool Function(ProgressDto item)? needsNetwork,
}) {
  if (items.isEmpty) return const [];
  final cards = [for (final item in items) resumeCard(item)];
  return [
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: Spacing.xl),
        child: MediaRail(
          title: waitingTitle(kind),
          cards: cards,
          progressOf: (card) => resumeFraction(items[cards.indexOf(card)]),
          dimmedOf: needsNetwork == null
              ? null
              : (card) => needsNetwork(items[cards.indexOf(card)]),
          dimmedTag: needsInternet,
          onTap: (card) => onOpen(items[cards.indexOf(card)]),
        ),
      ),
    ),
  ];
}

List<Widget> favoritesSection(
  TitleKind? kind,
  List<FavoriteDto> items,
  ValueChanged<FavoriteDto> onOpen,
  ValueChanged<FavoriteDto> onRemove, {
  bool Function(FavoriteDto item)? needsNetwork,
}) {
  final cards = [for (final item in items) favoriteCard(item)];
  FavoriteDto itemOf(MediaCardDto card) => items[cards.indexOf(card)];
  bool away(MediaCardDto card) => needsNetwork?.call(itemOf(card)) ?? false;
  String? tagOf(MediaCardDto card) {
    if (away(card)) return needsInternet;
    return kind == null ? titleKindLabel(titleKindOf(itemOf(card).kind)) : null;
  }

  return [
    const SliverToBoxAdapter(child: SectionTitle(text: 'Favorit')),
    if (items.isEmpty)
      SliverToBoxAdapter(child: EmptyNote(text: emptyFavorites(kind)))
    else
      MediaGridSliver(
        cards: cards,
        dimmedOf: away,
        tagOf: tagOf,
        onTap: (card) => onOpen(itemOf(card)),
        onRemove: (card) => onRemove(itemOf(card)),
      ),
  ];
}

List<Widget> historySection(
  TitleKind? kind,
  List<ProgressDto> items,
  ValueChanged<ProgressDto> onOpen,
  ValueChanged<ProgressDto> onRemove,
  VoidCallback onClear, {
  bool filtered = false,
}) {
  return [
    SliverToBoxAdapter(
      child: SectionTitle(
        text: 'Riwayat',
        trailing: items.isEmpty || filtered
            ? null
            : ShadButton.link(
                key: const Key('clear-history'),
                onPressed: onClear,
                size: ShadButtonSize.sm,
                child: const Text('Hapus semua'),
              ),
      ),
    ),
    SliverToBoxAdapter(
      child: items.isEmpty
          ? EmptyNote(text: emptyHistory(kind, filtered: filtered))
          : HistoryPanel(
              kind: kind,
              items: items,
              onOpen: onOpen,
              onRemove: onRemove,
            ),
    ),
  ];
}
