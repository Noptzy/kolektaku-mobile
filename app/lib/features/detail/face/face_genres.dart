import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/genre_names.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/touch_feel.dart';

const genreReach = 6.0;

class FaceGenres extends StatelessWidget {
  const FaceGenres({
    super.key,
    required this.genres,
    required this.bleed,
    this.onGenre,
  });

  final List<String> genres;
  final EdgeInsets bleed;
  final ValueChanged<String>? onGenre;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: bleed,
    child: Row(
      spacing: 8,
      children: [for (final genre in genres) _chip(context, genre)],
    ),
  );

  Widget _chip(BuildContext context, String genre) {
    final scheme = ShadTheme.of(context).colorScheme;
    final tap = onGenre;
    return TouchFeel(
      key: Key('genre-$genre'),
      onTap: tap == null ? null : () => tap(genre),
      builder: (context, {required pressed, required hovered}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: genreReach),
        child: AnimatedScale(
          scale: pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: hovered ? scheme.highest : scheme.secondary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              genreLabel(genre),
              style: words(
                12,
                16,
                weight: 500,
                spacing: 0.1,
                color: scheme.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
