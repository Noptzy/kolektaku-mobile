import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart' show LucideIcons;

import '../../../core/theme/app_icons.dart';
import '../../../data/providers/library_providers.dart';
import '../../../widgets/joined_buttons.dart';
import '../../library/save_title.dart';
import 'hero_item.dart';

class HeroActions extends ConsumerWidget {
  const HeroActions({super.key, required this.item, required this.onPlay});

  final HeroItem item;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedProvider(item.saved)).value ?? false;
    return JoinedButtons(
      main: (
        key: const Key('hero-play'),
        label: item.action,
        icon: item.waits
            ? LucideIcons.arrowRight
            : item.isBook
            ? AppIcons.book
            : AppIcons.play,
        onTap: onPlay,
      ),
      sides: [
        (
          key: const Key('hero-save'),
          label: saved ? 'Hapus dari Koleksi' : 'Simpan ke Koleksi',
          icon: saved ? AppIcons.bookmarkOn : AppIcons.bookmark,
          on: saved,
          onTap: () => toggleSaved(
            context,
            ref,
            item.saved,
            name: item.card.title,
            coverUrl: item.card.coverUrl,
            facts: factsOf(item.card),
          ),
        ),
      ],
    );
  }
}
