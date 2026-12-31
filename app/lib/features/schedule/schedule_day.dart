import 'package:flutter/widgets.dart';

import '../../core/dates.dart';
import '../../core/genre_names.dart';
import '../../src/rust/dto/schedule.dart';
import '../../widgets/timeline/time_card.dart';
import '../../widgets/timeline/time_row.dart';
import '../../widgets/wide_card.dart';
import 'schedule_logic.dart';

class ScheduleDayRow extends StatelessWidget {
  const ScheduleDayRow({
    super.key,
    required this.day,
    required this.now,
    required this.first,
    required this.onOpen,
  });

  final ScheduleDay day;
  final DateTime now;
  final bool first;
  final ValueChanged<ScheduledTitleDto> onOpen;

  WideCardData _data(ScheduledTitleDto title) {
    final airing = airingWords(title, now);
    return WideCardData(
      title: title.title,
      wideUrl: title.wideUrl,
      coverUrl: title.coverUrl,
      score: title.score,
      lead: airing.lead,
      note: airing.note,
      hot: airing.hot,
      extra: title.episodeName,
      genres: title.genres.map(genreLabel).join(' · '),
      plot: title.synopsis,
    );
  }

  @override
  Widget build(BuildContext context) => TimeRow(
    title: dayName(day.start, now),
    note: dayAndMonth(day.start),
    count: day.titles.length,
    first: first,
    folds: true,
    card: (index, place) {
      final title = day.titles[index];
      return TimeCard(
        data: _data(title),
        place: place,
        onTap: () => onOpen(title),
      );
    },
  );
}
