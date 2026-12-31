import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../films/film_cards.dart';
import '../films/film_progress.dart';

String unitText(double number) =>
    number == number.roundToDouble() ? '${number.round()}' : '$number';

String resumeMeta(MediaKindDto kind, double unitNumber) {
  final name = kind == MediaKindDto.anime ? 'Episode' : 'Chapter';
  return '$name ${unitText(unitNumber)}';
}

String progressMeta(ProgressDto progress) {
  final film = filmTargetIn(progress);
  return film == null
      ? resumeMeta(progress.kind, progress.unitNumber)
      : filmSpotLabel(film);
}

double? resumeFraction(ProgressDto progress) {
  if (progress.completed) return 1;
  if (progress.length <= 0) return null;
  return (progress.position / progress.length).clamp(0.0, 1.0);
}
