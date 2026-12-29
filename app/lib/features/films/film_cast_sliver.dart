import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/film_facts.dart';
import '../detail/character_sides.dart';

class FilmCastSliver extends StatelessWidget {
  const FilmCastSliver({super.key, required this.cast});

  final List<CastMemberDto> cast;

  @override
  Widget build(BuildContext context) {
    if (cast.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Text(
            'Data pemeran belum tersedia.',
            style: ShadTheme.of(context).textTheme.muted,
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.only(top: Spacing.sm),
      sliver: SliverList.builder(
        itemCount: cast.length,
        itemBuilder: (context, index) => _CastRow(member: cast[index]),
      ),
    );
  }
}

class _CastRow extends StatelessWidget {
  const _CastRow({required this.member});

  final CastMemberDto member;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final character = member.character;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.screenGutter,
        vertical: Spacing.sm,
      ),
      child: Row(
        spacing: Spacing.md,
        children: [
          CharacterPhoto(url: member.photoUrl),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.cardTitle,
                ),
                if (character != null)
                  Text(
                    'sebagai $character',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.cardMeta.copyWith(
                      color: theme.colorScheme.mutedForeground,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
