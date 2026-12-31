import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../core/theme/screen_room.dart';
import '../../../widgets/limited_data_label.dart';
import '../../../widgets/poster.dart';
import '../../../widgets/pressable.dart';
import '../detail_info.dart';
import 'face_genres.dart';
import 'face_story.dart';

const _gap = 14.0;
const _posterWidth = 240.0;
const _posterGap = 32.0;
const _posterRadius = 24.0;
const _posterShade = BoxShadow(
  color: Color(0x66000000),
  blurRadius: 36,
  offset: Offset(0, 12),
);

class TitleFace extends StatelessWidget {
  const TitleFace({
    super.key,
    required this.info,
    required this.words,
    required this.sides,
    this.tools,
    this.notice,
    this.onGenre,
    this.onPoster,
  });

  final DetailInfo info;
  final Widget words;
  final EdgeInsets sides;
  final Widget? tools;
  final String? notice;
  final ValueChanged<String>? onGenre;
  final VoidCallback? onPoster;

  @override
  Widget build(BuildContext context) {
    if (!ScreenRoom.of(context).wide) return _main(context, bleed: sides);
    return Padding(
      padding: sides,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _posterGap,
        children: [
          Pressable(
            key: const Key('title-poster'),
            onTap: onPoster,
            label: 'Lihat poster',
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_posterRadius),
                boxShadow: const [_posterShade],
              ),
              child: SizedBox(
                width: _posterWidth,
                child: Poster(url: info.coverUrl, radius: _posterRadius),
              ),
            ),
          ),
          Expanded(child: _main(context, bleed: EdgeInsets.zero)),
        ],
      ),
    );
  }

  Widget _main(BuildContext context, {required EdgeInsets bleed}) {
    final story = info.synopsis.trim();
    final text = ShadTheme.of(context).textTheme;
    final next = info.nextUp;
    final note = notice;
    final buttons = tools;
    Widget inside(Widget child) => Padding(padding: bleed, child: child);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        inside(words),
        if (note != null) ...[
          const SizedBox(height: _gap),
          inside(FaceNote(key: const Key('detail-notice'), text: note)),
        ],
        if (info.genres.isNotEmpty) ...[
          const SizedBox(height: _gap - genreReach),
          FaceGenres(genres: info.genres, bleed: bleed, onGenre: onGenre),
          const SizedBox(height: _gap - genreReach),
        ] else
          const SizedBox(height: _gap),
        if (next != null) ...[
          inside(FaceNote(key: const Key('title-next'), text: next)),
          const SizedBox(height: _gap),
        ],
        if (story.isNotEmpty)
          inside(FaceStory(text: story))
        else
          inside(Text('Sinopsis belum tersedia.', style: text.muted)),
        if (info.limited) ...[
          const SizedBox(height: Spacing.sm),
          inside(const LimitedDataLabel()),
        ],
        if (buttons != null) ...[
          const SizedBox(height: _gap + 6),
          inside(Align(alignment: Alignment.centerLeft, child: buttons)),
        ],
      ],
    );
  }
}

class FaceNote extends StatelessWidget {
  const FaceNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: theme.textTheme.body.copyWith(
          color: theme.colorScheme.onTertiaryContainer,
        ),
      ),
    );
  }
}
