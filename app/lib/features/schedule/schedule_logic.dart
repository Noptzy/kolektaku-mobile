import '../../core/dates.dart';
import '../../core/labels.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/schedule.dart';

enum ScheduleKind {
  all('Semua'),
  anime('Anime'),
  series('Series'),
  film('Film');

  const ScheduleKind(this.label);

  final String label;
}

typedef ScheduleDay = ({DateTime start, List<ScheduledTitleDto> titles});
typedef AiringWords = ({String lead, String? note, bool hot});

ScheduleKind kindOfTitle(ScheduledTitleDto title) => switch (title.film?.kind) {
  null => ScheduleKind.anime,
  FilmKindDto.series => ScheduleKind.series,
  FilmKindDto.movie => ScheduleKind.film,
};

DateTime dayStart(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);

DateTime momentOf(ScheduledTitleDto title) {
  final moment = DateTime.fromMillisecondsSinceEpoch(
    title.atSecs * 1000,
    isUtc: true,
  );
  if (title.timed) return moment.toLocal();
  return DateTime(moment.year, moment.month, moment.day);
}

DateTime dayOfTitle(ScheduledTitleDto title) => dayStart(momentOf(title));

bool isPast(ScheduledTitleDto title, DateTime now) =>
    dayOfTitle(title).isBefore(dayStart(now));

int _byTime(ScheduledTitleDto one, ScheduledTitleDto two) {
  if (one.timed != two.timed) return one.timed ? -1 : 1;
  return one.timed ? one.atSecs.compareTo(two.atSecs) : 0;
}

List<ScheduledTitleDto> _inOrder(List<ScheduledTitleDto> titles) {
  final placed = titles.indexed.toList()
    ..sort((one, two) {
      final order = _byTime(one.$2, two.$2);
      return order != 0 ? order : one.$1.compareTo(two.$1);
    });
  return [for (final (_, title) in placed) title];
}

List<ScheduleDay> scheduleDays(
  List<ScheduledTitleDto> titles, {
  required bool past,
}) {
  final grouped = <DateTime, List<ScheduledTitleDto>>{};
  for (final title in titles) {
    grouped.putIfAbsent(dayOfTitle(title), () => []).add(title);
  }
  final starts = grouped.keys.toList()
    ..sort((one, two) => past ? two.compareTo(one) : one.compareTo(two));
  return [
    for (final start in starts)
      (start: start, titles: _inOrder(grouped[start]!)),
  ];
}

int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String dayName(DateTime start, DateTime now) =>
    switch (_daysBetween(now, start)) {
      -1 => 'Kemarin',
      0 => 'Hari ini',
      1 => 'Besok',
      _ => weekdayName(start),
    };

String zoneText(Duration offset) {
  final minutes = offset.inMinutes.abs();
  final sign = offset.isNegative ? '-' : '+';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (minutes == 0) return 'GMT';
  if (rest == 0) return 'GMT$sign$hours';
  return 'GMT$sign$hours:${rest.toString().padLeft(2, '0')}';
}

String? unitOfTitle(ScheduledTitleDto title) {
  final first = title.episode;
  if (first == null) return null;
  final last = title.lastEpisode;
  final number = last == null || last <= first ? '$first' : '$first–$last';
  final season = title.season;
  return season == null ? 'Episode $number' : 'S$season E$number';
}

AiringWords airingWords(ScheduledTitleDto title, DateTime now) {
  final kind = formatLabel(title.format) ?? kindOfTitle(title).label;
  final unit = unitOfTitle(title);
  final aired = title.timed
      ? !momentOf(title).isAfter(now)
      : isPast(title, now);
  final done = unit == null ? 'Sudah rilis' : 'Sudah tayang';
  final lead = aired
      ? done
      : title.timed
      ? clockText(momentOf(title))
      : kind;
  final named = unit == null && lead != kind ? kind : null;
  return (lead: lead, note: unit ?? named, hot: aired);
}
