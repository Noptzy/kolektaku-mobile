import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/highlight.dart';
import 'collection_sections.dart';

class HighlightsSection extends StatelessWidget {
  const HighlightsSection({
    super.key,
    required this.items,
    required this.onOpen,
    required this.onRemove,
  });

  final List<HighlightDto> items;
  final ValueChanged<HighlightDto> onOpen;
  final ValueChanged<HighlightDto> onRemove;

  @override
  Widget build(BuildContext context) => SliverMainAxisGroup(
    slivers: [
      const SliverToBoxAdapter(child: SectionTitle(text: 'Sorotan')),
      if (items.isEmpty)
        const SliverToBoxAdapter(
          child: EmptyNote(
            text: 'Belum ada sorotan. Tahan kata di novel lalu pilih Sorot.',
          ),
        )
      else
        SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: Spacing.md),
          itemBuilder: (context, index) => HighlightCard(
            item: items[index],
            onOpen: () => onOpen(items[index]),
            onRemove: () => onRemove(items[index]),
          ),
        ),
    ],
  );
}

class HighlightCard extends StatelessWidget {
  const HighlightCard({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onRemove,
  });

  final HighlightDto item;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Padding(
      padding: ScreenRoom.of(context).sides,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                key: const Key('highlight-accent'),
                width: 3,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.quote,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.p,
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      '${item.title}  ·  ${item.chapterLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.muted,
                    ),
                  ],
                ),
              ),
              ShadIconButton.ghost(
                key: Key('remove-highlight-${item.id}'),
                icon: const Icon(AppIcons.delete),
                onPressed: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
