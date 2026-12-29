enum EmbedSignal { ready, play, pause, seeked, time, ended, error, qualities }

class EmbedEvent {
  const EmbedEvent(
    this.signal, {
    this.at = Duration.zero,
    this.length = Duration.zero,
    this.heights = const [],
  });

  final EmbedSignal signal;
  final Duration at;
  final Duration length;
  final List<int> heights;
}

Duration _seconds(Object? value) {
  if (value is! num || !value.isFinite || value <= 0) return Duration.zero;
  return Duration(milliseconds: (value * 1000).round());
}

List<int> _heights(Object? value) => value is List
    ? [for (final height in value.whereType<num>()) height.toInt()]
    : const [];

EmbedEvent? embedEventOf(List<Object?> arguments) {
  if (arguments.isEmpty) return null;
  for (final signal in EmbedSignal.values) {
    if (signal.name != arguments.first) continue;
    return EmbedEvent(
      signal,
      at: _seconds(arguments.elementAtOrNull(1)),
      length: _seconds(arguments.elementAtOrNull(2)),
      heights: _heights(arguments.elementAtOrNull(1)),
    );
  }
  return null;
}
