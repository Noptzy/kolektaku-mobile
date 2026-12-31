import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/gateway_providers.dart';
import '../../data/providers/home_providers.dart';
import '../../data/providers/library_providers.dart';
import '../../data/providers/toast_providers.dart';
import '../../src/rust/dto/highlight.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../core/title_kind.dart';
import '../films/film_history_actions.dart';
import '../films/film_progress.dart';
import 'collection_logic.dart';
import 'collection_shelf.dart';
import 'confirm_sheet.dart';

class CollectionActions {
  const CollectionActions({required this.context, required this.ref});

  final BuildContext context;
  final WidgetRef ref;

  void refresh() {
    ref.invalidate(highlightsProvider);
    refreshFilmHistory(ref);
    for (final kind in MediaKindDto.values) {
      ref.invalidate(historyProvider(kind));
      ref.invalidate(continueProvider(kind));
      ref.invalidate(savedTitlesProvider(kind));
    }
    ref.invalidate(savedProvider);
  }

  void _offerUndo(String message, Future<void> Function() undo) {
    if (!context.mounted) return;
    ref
        .read(swipeToastProvider.notifier)
        .show(
          message: message,
          actionLabel: 'Urungkan',
          onAction: () async {
            await undo();
            refresh();
          },
        );
  }

  Future<void> removeHistory(ProgressDto progress) async {
    if (filmTargetIn(progress) != null) return removeFilmHistory(ref, progress);
    final library = ref.read(libraryGatewayProvider);
    await library.removeProgress(
      progress.kind,
      progress.reference,
      progress.unitNumber,
    );
    refresh();
    _offerUndo('Dihapus dari riwayat.', () => library.saveProgress(progress));
  }

  Future<void> removeFavorite(FavoriteDto favorite) async {
    final agreed = await confirmSheet(
      context,
      title: 'Hapus dari Disimpan?',
      message: '${favorite.title} akan dihapus dari Koleksi.',
      confirmLabel: 'Hapus',
    );
    if (!agreed) return;
    final library = ref.read(libraryGatewayProvider);
    await library.toggleFavorite(favorite);
    refresh();
    _offerUndo('Dihapus dari Disimpan.', () async {
      final still = await library.isFavorite(favorite.kind, favorite.reference);
      if (!still) await library.toggleFavorite(favorite);
    });
  }

  Future<void> removeHighlight(HighlightDto item) async {
    final agreed = await confirmSheet(
      context,
      title: 'Hapus sorotan?',
      message: 'Sorotan ini akan dihapus dari Koleksi dan dari novelnya.',
      confirmLabel: 'Hapus',
    );
    if (!agreed) return;
    await ref.read(highlightGatewayProvider).remove(item.id);
    ref.invalidate(highlightsProvider);
  }

  Future<void> clearHistory(TitleKind? kind) async {
    final agreed = await confirmSheet(
      context,
      title: 'Hapus semua riwayat?',
      message: clearHistoryMessage(kind),
      confirmLabel: 'Hapus semua',
    );
    if (!agreed) return;
    for (final one in kindsIn(kind)) {
      final media = one.media;
      if (media == null) {
        await ref.read(filmGatewayProvider).clearHistory();
      } else {
        await ref.read(libraryGatewayProvider).clearHistory(media);
      }
    }
    refresh();
  }
}
