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

String formatAiring(BigInt epochSeconds) {
  final time = DateTime.fromMillisecondsSinceEpoch(
    epochSeconds.toInt() * 1000,
    isUtc: true,
  ).toLocal();
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '${time.day} ${_months[time.month - 1]} ${time.year}, $hour.$minute';
}
