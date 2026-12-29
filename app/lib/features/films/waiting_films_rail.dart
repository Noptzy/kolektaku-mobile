import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/media_card.dart';
import '../../widgets/media_rail.dart';
import '../../widgets/rail.dart';
import '../../data/providers/gateway_providers.dart';
import 'film_cards.dart';
import 'film_providers.dart';

class WaitingFilmsRail extends ConsumerWidget {
  const WaitingFilmsRail({super.key, required this.onOpen});

  final ValueChanged<FilmRefDto> onOpen;

  Future<void> _forget(WidgetRef ref, FilmProgressDto progress) async {
    await ref.read(filmGatewayProvider).forget(progress.target.reference);
    ref.invalidate(waitingFilmsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(waitingFilmsProvider).value ?? const [];
    if (waiting.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xl),
      child: Rail(
        title: 'Lanjut nonton',
        height: MediaRail.heightFor(
          Sizes.railPosterWidth,
          MediaQuery.textScalerOf(context),
        ),
        itemCount: waiting.length,
        itemBuilder: (context, index) {
          final progress = waiting[index];
          return SizedBox(
            width: Sizes.railPosterWidth,
            child: MediaCard(
              card: waitingCard(progress),
              progress: filmShare(progress),
              onRemove: () => _forget(ref, progress),
              onTap: () => onOpen(progress.target.reference),
            ),
          );
        },
      ),
    );
  }
}
