import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../data/providers/download_providers.dart';
import '../../data/providers/library_providers.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/dock_inset.dart';
import '../../widgets/state_view.dart';
import 'offline_banner.dart';
import 'offline_shelf_view.dart';
import 'offline_titles.dart';

class OfflineHome extends ConsumerWidget {
  const OfflineHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = <ProgressDto>[
      for (final kind in MediaKindDto.values)
        ...?ref.watch(historyProvider(kind)).value,
    ];
    final shelves = offlineShelves(ref.watch(downloadsProvider), history);
    return ColoredBox(
      key: const Key('offline-home'),
      color: ShadTheme.of(context).colorScheme.background,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    ScreenRoom.of(context).sides +
                    const EdgeInsets.only(top: 24, bottom: Spacing.lg),
                child: Text(
                  'Tontonan offline',
                  style: ShadTheme.of(context).textTheme.headline,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: OfflineBanner()),
            const SliverToBoxAdapter(child: SizedBox(height: Spacing.md)),
            if (shelves.isEmpty)
              const SliverToBoxAdapter(
                child: StateView.empty(
                  key: Key('offline-empty'),
                  title: 'Belum ada unduhan',
                  message:
                      'Unduh episode saat terhubung internet agar bisa '
                      'ditonton di sini tanpa kuota.',
                ),
              )
            else
              SliverList.builder(
                itemCount: shelves.length,
                itemBuilder: (context, index) => OfflineShelfView(
                  key: ValueKey('offline-shelf-$index'),
                  shelf: shelves[index],
                ),
              ),
            const SliverToBoxAdapter(child: DockSpace()),
          ],
        ),
      ),
    );
  }
}
