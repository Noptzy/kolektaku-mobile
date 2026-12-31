import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/screen_room.dart';
import '../../../src/rust/dto/art.dart';
import '../../../src/rust/dto/media.dart';
import '../../../widgets/balanced_text.dart';
import '../../../widgets/title_logo.dart';
import '../detail_info.dart';
import 'face_facts.dart';
import 'title_facts.dart';

class FaceWords extends StatelessWidget {
  const FaceWords({
    super.key,
    required this.info,
    required this.logo,
    required this.waiting,
    required this.isFilm,
    this.onFact,
  });

  final DetailInfo info;
  final TitleLogoDto? logo;
  final bool waiting;
  final bool isFilm;
  final VoidCallback? Function(TitleFact fact)? onFact;

  Widget _name(BuildContext context, {required bool wide}) {
    final theme = ShadTheme.of(context);
    final style = wide
        ? theme.textTheme.faceTitleWide
        : theme.textTheme.faceTitle;
    return Semantics(
      header: true,
      child: BalancedText(
        info.title,
        key: const Key('title-name'),
        maxLines: 3,
        style: style.copyWith(color: theme.colorScheme.foreground),
      ),
    );
  }

  Widget _quiet(BuildContext context, String text) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: ShadTheme.of(context).textTheme.body
        .copyWith(color: ShadTheme.of(context).colorScheme.mutedForeground),
  );

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final wide = ScreenRoom.of(context).wide;
    final mark = logo;
    final kudos = info.kudos;
    final author = info.author;
    final others = otherNames(
      title: info.title,
      native: info.nativeTitle,
      english: info.englishTitle,
      withLogo: mark != null && !isFilm && info.kind == MediaKindDto.anime,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        if (kudos != null)
          Text(
            kudos,
            key: const Key('title-kudos'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: words(
              12,
              16,
              weight: 600,
              spacing: 0.5,
              color: theme.colorScheme.primary,
            ),
          ),
        if (mark == null)
          Opacity(
            opacity: waiting ? 0 : 1,
            child: _name(context, wide: wide),
          )
        else
          Padding(
            padding: EdgeInsets.fromLTRB(0, wide ? 6 : 4, 0, wide ? 8 : 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TitleLogo(
                title: info.title,
                url: mark.url,
                ratio: mark.ratio,
                scale: wide ? LogoScale.wideFace : LogoScale.face,
                fallback: _name(context, wide: wide),
              ),
            ),
          ),
        if (others.isNotEmpty) _quiet(context, others),
        FaceFacts(score: info.score, facts: info.facts, onFact: onFact),
        if (author != null) _quiet(context, author),
      ],
    );
  }
}
