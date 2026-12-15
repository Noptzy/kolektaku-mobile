import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../widgets/source_logo.dart';
import 'offline_titles.dart';

const offlineCoverWidth = 64.0;
const offlineCoverHeight = 92.0;

class OfflineCover extends ConsumerWidget {
  const OfflineCover({super.key, required this.shelf});

  final OfflineShelf shelf;

  Widget _cached(Widget initial) {
    final url = shelf.coverUrl;
    if (url == null) return initial;
    return CachedNetworkImage(
      key: const Key('offline-cover-cached'),
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, _) => initial,
      errorWidget: (_, _, _) => initial,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final key = (kind: shelf.kind, reference: shelf.reference);
    final bytes = ref.watch(offlineTitleProvider(key)).value?.cover;
    final initial = ColoredBox(
      color: theme.colorScheme.muted,
      child: Center(
        child: Text(
          logoInitial(shelf.title),
          style: theme.textTheme.large.copyWith(
            color: theme.colorScheme.mutedForeground,
          ),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.card),
      child: SizedBox(
        width: offlineCoverWidth,
        height: offlineCoverHeight,
        child: bytes == null
            ? _cached(initial)
            : Image.memory(
                bytes,
                key: const Key('offline-cover-image'),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => initial,
              ),
      ),
    );
  }
}
