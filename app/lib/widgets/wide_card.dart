import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';
import '../core/theme/screen_room.dart';
import 'touch_feel.dart';
import 'wide_art.dart';
import 'wide_card_words.dart';

const _artRows = 5;

@immutable
class WideCardData {
  const WideCardData({
    required this.title,
    this.wideUrl,
    this.coverUrl,
    this.score,
    this.lead,
    this.note,
    this.hot = false,
    this.extra,
    this.genres,
    this.plot,
  });

  final String title;
  final String? wideUrl;
  final String? coverUrl;
  final double? score;
  final String? lead;
  final String? note;
  final bool hot;
  final String? extra;
  final String? genres;
  final String? plot;

  WideCardData withPlot(String? told) => WideCardData(
    title: title,
    wideUrl: wideUrl,
    coverUrl: coverUrl,
    score: score,
    lead: lead,
    note: note,
    hot: hot,
    extra: extra,
    genres: genres,
    plot: told,
  );
}

class WideCard extends StatelessWidget {
  const WideCard({
    super.key,
    required this.data,
    this.onTap,
    this.onTitle,
    this.more = false,
    this.artWidth,
    this.sideGap = 14,
    this.plotLines = 3,
    this.mark,
  });

  final WideCardData data;
  final VoidCallback? onTap;
  final VoidCallback? onTitle;
  final bool more;
  final double? artWidth;
  final double sideGap;
  final int plotLines;
  final Widget? mark;

  @override
  Widget build(BuildContext context) {
    final beside = artWidth;
    return TouchFeel(
      onTap: onTap,
      builder: (context, {required pressed, required hovered}) {
        final art = WideArt(
          wideUrl: data.wideUrl,
          coverUrl: data.coverUrl,
          score: data.score,
          pressed: pressed,
          hovered: hovered,
          mark: mark,
        );
        if (beside == null) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              art,
              const SizedBox(height: 10),
              ..._words(context, side: false),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: beside, child: art),
            SizedBox(width: sideGap),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: Spacing.xs, bottom: _spareRoom),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _words(context, side: true),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  double get _spareRoom {
    final lines =
        1 +
        (data.lead == null && data.note == null ? 0 : 1) +
        ((data.extra ?? '').isEmpty ? 0 : 1) +
        (more ? 1 : 0);
    return wideWordGap * (_artRows - lines);
  }

  List<Widget> _words(BuildContext context, {required bool side}) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    final extra = data.extra;
    final wide = ScreenRoom.of(context).wide;
    final title = Text(
      data.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.wideCardTitle.copyWith(color: scheme.foreground),
    );
    return [
      if (data.lead != null || data.note != null) ...[
        WideCardLine(lead: data.lead, note: data.note, hot: data.hot),
        const SizedBox(height: wideWordGap),
      ],
      if (onTitle == null)
        title
      else
        TouchFeel(
          onTap: onTitle,
          builder: (context, {required pressed, required hovered}) => title,
        ),
      if (extra != null && extra.isNotEmpty) ...[
        const SizedBox(height: wideWordGap),
        Text(
          extra,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.body.copyWith(color: scheme.mutedForeground),
        ),
      ],
      if (more)
        WideCardMore(
          genres: data.genres,
          plot: data.plot,
          plotLines: plotLines,
          roomy: wide && side,
        ),
    ];
  }
}
