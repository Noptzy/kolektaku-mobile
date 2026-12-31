import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/url_opener.dart';
import '../../src/rust/dto/credits.dart';
import '../../widgets/full_overlay.dart';
import '../../widgets/tonal_button.dart';
import 'trailer_player.dart';

const _widest = 1100.0;

Future<void> showTrailer(
  BuildContext context,
  TrailerDto trailer, {
  required String title,
}) => showFullOverlay(
  context,
  title: title,
  builder: (context) => TrailerBody(trailer: trailer),
);

class TrailerBody extends ConsumerWidget {
  const TrailerBody({super.key, required this.trailer});

  final TrailerDto trailer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(trailerPlayerProvider);
    final address = trailerUrl(trailer.site, trailer.videoId);
    final youtube = trailer.site.toLowerCase().trim() == 'youtube';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _widest),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              Flexible(
                child: GestureDetector(
                  onTap: () {},
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: player(context, trailer),
                    ),
                  ),
                ),
              ),
              if (address != null)
                TonalButton(
                  key: const Key('trailer-external'),
                  label: youtube ? 'Buka di YouTube' : 'Buka di aplikasi lain',
                  onTap: () => ref.read(urlOpenerProvider).open(address),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
