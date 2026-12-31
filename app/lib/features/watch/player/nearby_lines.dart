import '../../../src/rust/dto/cues.dart';

const nearbyCount = 120;
const _worthSplitting = 200;

typedef LineSpan = ({int from, int to});

LineSpan? nearbyLines(List<CueDto> lines, Duration position) {
  if (lines.length <= _worthSplitting) return null;
  final now = BigInt.from(position.inMilliseconds);
  final next = lines.indexWhere((line) => line.endMs > now);
  final last = lines.length - nearbyCount;
  final from = next < 0 ? last : next.clamp(0, last);
  return (from: from, to: from + nearbyCount);
}

List<CueDto> withNearby(
  List<CueDto> lines,
  LineSpan span,
  List<CueDto> translated,
) => [...lines.take(span.from), ...translated, ...lines.skip(span.to)];
