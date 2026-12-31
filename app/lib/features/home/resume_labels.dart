import 'dart:math' as math;

import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../films/film_progress.dart';
import 'resume_card.dart';

const _secondsPerMinute = 60;
const _minutesPerHour = 60;

String agoLabel(DateTime now, BigInt updatedAtSecs) {
  final then = DateTime.fromMillisecondsSinceEpoch(
    updatedAtSecs.toInt() * 1000,
    isUtc: true,
  );
  final gap = now.toUtc().difference(then);
  if (gap.inMinutes < 1) return 'Baru saja';
  if (gap.inMinutes < 60) return '${gap.inMinutes} mnt lalu';
  if (gap.inHours < 24) return '${gap.inHours} jam lalu';
  if (gap.inDays < 2) return 'Kemarin';
  if (gap.inDays < 7) return '${gap.inDays} hari lalu';
  if (gap.inDays < 14) return 'Minggu lalu';
  if (gap.inDays < 30) return '${gap.inDays ~/ 7} minggu lalu';
  return 'Lebih sebulan lalu';
}

String? remainingLabel(ProgressDto progress) {
  if (progress.completed) return 'Selesai';
  if (progress.length <= 0) return null;
  return switch (progress.kind) {
    MediaKindDto.anime => _timeLeft(progress),
    MediaKindDto.manga =>
      'hal. ${progress.position.round()}/${progress.length.round()}',
    MediaKindDto.novel => '${percentDone(progress)}% dibaca',
  };
}

String _timeLeft(ProgressDto progress) {
  final left = progress.length - progress.position;
  final minutes = math.max(1, (left / _secondsPerMinute).round());
  final hours = minutes ~/ _minutesPerHour;
  if (hours == 0) return 'sisa $minutes mnt';
  return 'sisa $hours jam ${minutes % _minutesPerHour} mnt';
}

String resumeDetail(ProgressDto progress) {
  final film = filmTargetIn(progress);
  final unit = switch (film?.reference.kind) {
    null => resumeMeta(progress.kind, progress.unitNumber),
    FilmKindDto.movie => null,
    FilmKindDto.series => 'Musim ${film!.season} · Episode ${film.episode}',
  };
  return [?unit, ?remainingLabel(progress)].join(' · ');
}

int percentDone(ProgressDto progress) {
  if (progress.length <= 0) return 0;
  return (progress.position / progress.length * 100).clamp(0, 100).round();
}
