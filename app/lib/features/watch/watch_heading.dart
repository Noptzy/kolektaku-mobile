import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/dates.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../src/rust/dto/art.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/title_logo.dart';
import '../../widgets/touch_feel.dart';
import '../detail/episode_info_map.dart';
import '../detail/face/face_story.dart';
import 'watch_labels.dart';
import 'watch_request.dart';
import 'watch_shelf.dart';

typedef WatchWords = ({
  String title,
  String? name,
  String facts,
  String story,
  bool lone,
});

WatchWords watchWords({
  required WatchRequest request,
  required EpisodeInfos infos,
  required double current,
  required int count,
  WatchShelf shelf = const WatchShelf(),
}) {
  final info = infos[current];
  final named = episodeName(infos, current);
  final movie = isMovie(request);
  final lone = movie || (count == 1 && named == null);
  final marked = shelf.logo != null;
  final minutes = info?.minutes ?? (lone ? shelf.minutes : null);
  final score = info?.score ?? 0;
  final overview = episodeSummary(info);
  return (
    title: request.title,
    name: movie || (lone && marked)
        ? null
        : named ?? 'Episode ${numberBadge(current)}',
    lone: lone,
    facts: [
      if (marked && !request.isFilm) request.title,
      if (movie)
        ?shelf.year?.toString()
      else if (named != null || request.isFilm)
        unitName(request, current),
      if (minutes != null && minutes > 0) '$minutes menit',
      if (info?.airDay case final day?) formatDay(day),
      if (score > 0) 'skor ${score.toStringAsFixed(1)}',
    ].join(' · '),
    story: overview.isEmpty ? request.synopsis?.trim() ?? '' : overview,
  );
}

class WatchHeading extends StatelessWidget {
  const WatchHeading({
    super.key,
    required this.words,
    this.logo,
    this.isMovie = false,
    this.onDetail,
  });

  final WatchWords words;
  final TitleLogoDto? logo;
  final bool isMovie;
  final VoidCallback? onDetail;

  @override
  Widget build(BuildContext context) {
    final mark = logo;
    final big = mark == null && isMovie ? words.title : words.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: mark == null
              ? _WordDoor(
                  label: isMovie ? 'Detail film' : words.title,
                  onTap: onDetail,
                )
              : _MarkDoor(title: words.title, logo: mark, onTap: onDetail),
        ),
        if (big != null) _Name(text: big),
        if (words.facts.isNotEmpty) _Facts(text: words.facts),
        if (words.story.isNotEmpty)
          FaceStory(
            key: ValueKey(words.story),
            text: words.story,
            folded: 2,
            widest: double.infinity,
          ),
      ],
    );
  }
}

class _Name extends StatelessWidget {
  const _Name({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: BalancedText(
      text,
      key: const Key('watch-name'),
      style: words(
        26,
        32,
        weight: 750,
        spacing: -0.3,
        color: ShadTheme.of(context).colorScheme.foreground,
      ),
    ),
  );
}

class _Facts extends StatelessWidget {
  const _Facts({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    key: const Key('watch-facts'),
    style: words(
      14,
      20,
      color: ShadTheme.of(context).colorScheme.mutedForeground,
    ),
  );
}

class _WordDoor extends StatelessWidget {
  const _WordDoor({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TouchFeel(
    key: const Key('watch-detail'),
    onTap: onTap,
    builder: (context, {required pressed, required hovered}) => Text(
      label,
      key: const Key('watch-title'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: words(
        14,
        20,
        weight: 500,
        color: ShadTheme.of(context).colorScheme.primary,
      ),
    ),
  );
}

class _MarkDoor extends StatelessWidget {
  const _MarkDoor({
    required this.title,
    required this.logo,
    required this.onTap,
  });

  final String title;
  final TitleLogoDto logo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TouchFeel(
    key: const Key('watch-detail'),
    onTap: onTap,
    label: 'Detail $title',
    builder: (context, {required pressed, required hovered}) => AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: hovered || pressed ? 0.8 : 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 6, 0, 8),
        child: TitleLogo(
          title: title,
          url: logo.url,
          ratio: logo.ratio,
          scale: LogoScale.watch,
          shaded: false,
          fallback: _Name(text: title),
        ),
      ),
    ),
  );
}
