import '../src/rust/dto/credits.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const _weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];
const _fullMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String weekdayName(DateTime day) => _weekdays[day.weekday - 1];

String dayAndMonth(DateTime day) => '${day.day} ${_fullMonths[day.month - 1]}';

String clockText(DateTime moment) =>
    '${moment.hour.toString().padLeft(2, '0')}.'
    '${moment.minute.toString().padLeft(2, '0')}';

String airingMoment(DateTime moment) =>
    '${weekdayName(moment)}, ${dayAndMonth(moment)} pukul ${clockText(moment)}';

String briefLength(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest mnt';
  return rest == 0 ? '${hours}j' : '${hours}j ${rest}m';
}

String? formatDate(DateDto date) {
  final year = date.year;
  if (year == null) return null;
  final month = date.month;
  if (month == null || month < 1 || month > 12) return '$year';
  final day = date.day;
  final name = _months[month - 1];
  return day == null ? '$name $year' : '$day $name $year';
}

String formatDay(int daysSinceEpoch) {
  final date = DateTime.utc(1970).add(Duration(days: daysSinceEpoch));
  return '${date.day} ${_months[date.month - 1]} ${date.year}';
}

String formatLength(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest menit';
  return rest == 0 ? '$hours jam' : '$hours jam $rest menit';
}

DateDto dateOfDay(int daysSinceEpoch) {
  final date = DateTime.utc(1970).add(Duration(days: daysSinceEpoch));
  return DateDto(year: date.year, month: date.month, day: date.day);
}

String? formatSpan(DateDto begin, DateDto end) {
  final from = formatDate(begin);
  final to = formatDate(end);
  if (from == null || to == null || from == to) return from ?? to;
  final whole = begin.day != null && end.day != null;
  if (!whole || begin.year != end.year) return '$from – $to';
  if (begin.month == end.month) return '${begin.day}–$to';
  return '${begin.day} ${_months[begin.month! - 1]} – $to';
}

String? runningTime(DateDto begin, DateDto end, {required bool? running}) {
  final from = formatDate(begin);
  if (from == null) return null;
  return switch (running) {
    true => 'Sejak $from',
    false => formatSpan(begin, end),
    null => from,
  };
}
