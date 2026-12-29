import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../platform/trailer_embed.dart';
import '../../src/rust/dto/credits.dart';
import '../detail/trailer_sheet.dart';

class FilmTrailerButton extends StatelessWidget {
  const FilmTrailerButton({super.key, required this.trailer});

  final TrailerDto trailer;

  @override
  Widget build(BuildContext context) {
    if (trailerEmbedUrl(trailer.site, trailer.videoId) == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        Spacing.md,
        Spacing.screenGutter,
        0,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ShadButton.outline(
          key: const Key('film-trailer'),
          onPressed: () => showTrailerSheet(context, trailer),
          leading: const Icon(LucideIcons.circlePlay, size: 16),
          child: const Text('Trailer'),
        ),
      ),
    );
  }
}
