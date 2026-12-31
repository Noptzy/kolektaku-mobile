import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/translation_providers.dart';
import '../wide_card.dart';
import 'time_row.dart';

class TimeCard extends ConsumerWidget {
  const TimeCard({
    super.key,
    required this.data,
    required this.place,
    required this.onTap,
    this.onTitle,
    this.mark,
  });

  final WideCardData data;
  final TimePlace place;
  final VoidCallback? onTap;
  final VoidCallback? onTitle;
  final Widget? mark;

  String? _story(WidgetRef ref) {
    final story = data.plot;
    if (story == null || !place.shape.isSparse(place.among)) return null;
    final said = shownFor(
      ref.watch(translatedTextsProvider(TextBatch([story]))),
      [story],
    );
    return said.translated ? said.texts.first : story;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:shape, :among, :width) = place;
    return WideCard(
      data: data.withPlot(_story(ref)),
      more: shape.isSparse(among),
      artWidth: shape.isBeside(among) ? shape.artWidth(among, width) : null,
      sideGap: shape.sideGap(among),
      plotLines: shape.plotLines(among),
      mark: mark,
      onTap: onTap,
      onTitle: onTitle,
    );
  }
}
