import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/screen_room.dart';

const wideWordGap = 2.0;
const _noteShare = 0.75;
const _plotWidth = 540.0;

class WideCardLine extends StatelessWidget {
  const WideCardLine({
    super.key,
    required this.lead,
    required this.note,
    required this.hot,
  });

  final String? lead;
  final String? note;
  final bool hot;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final scheme = ShadTheme.of(context).colorScheme;
    final style = wide ? words(14, 20) : words(13, 18);
    final first = lead;
    final second = note;
    return LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          if (first != null)
            Flexible(
              child: Text(
                first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(
                  fontWeight: const FontWeight(650),
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: hot ? scheme.primary : scheme.foreground,
                ),
              ),
            ),
          if (first != null && second != null && second.isNotEmpty)
            Container(
              width: 1,
              height: 12,
              margin: EdgeInsets.symmetric(horizontal: wide ? 9 : 7),
              color: scheme.outline,
            ),
          if (second != null)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: first == null
                    ? box.maxWidth
                    : box.maxWidth * _noteShare,
              ),
              child: Text(
                second,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(color: scheme.mutedForeground),
              ),
            ),
        ],
      ),
    );
  }
}

class WideCardMore extends StatelessWidget {
  const WideCardMore({
    super.key,
    required this.genres,
    required this.plot,
    required this.plotLines,
    required this.roomy,
  });

  final String? genres;
  final String? plot;
  final int plotLines;
  final bool roomy;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final kinds = genres ?? '';
    final story = plot ?? '';
    final showKinds = kinds.isNotEmpty && (wide || story.isEmpty);
    if (!showKinds && story.isEmpty) return const SizedBox.shrink();
    final base = roomy
        ? words(15, 21)
        : wide
        ? words(14, 20)
        : words(13, 18);
    final style = base.copyWith(
      color: ShadTheme.of(context).colorScheme.mutedForeground,
    );
    return Padding(
      padding: EdgeInsets.only(top: wideWordGap + (roomy ? 4 : 2)),
      child: Align(
        alignment: Alignment.topLeft,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: roomy ? _plotWidth : double.infinity,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: roomy ? 6 : 4,
            children: [
              if (showKinds)
                Text(
                  kinds,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              if (story.isNotEmpty)
                Text(
                  story,
                  maxLines: plotLines,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
