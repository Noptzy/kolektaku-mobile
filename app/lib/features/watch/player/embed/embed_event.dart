enum EmbedSignal { ready, play, pause, seeked, time, ended, error, fullscreen }

class EmbedEvent {
  const EmbedEvent(
    this.signal, {
    this.at = Duration.zero,
    this.length = Duration.zero,
  });

  final EmbedSignal signal;
  final Duration at;
  final Duration length;
}

Duration _seconds(Object? value) {
  if (value is! num || !value.isFinite || value <= 0) return Duration.zero;
  return Duration(milliseconds: (value * 1000).round());
}

EmbedEvent? embedEventOf(List<Object?> arguments) {
  if (arguments.isEmpty) return null;
  for (final signal in EmbedSignal.values) {
    if (signal.name != arguments.first) continue;
    return EmbedEvent(
      signal,
      at: _seconds(arguments.elementAtOrNull(1)),
      length: _seconds(arguments.elementAtOrNull(2)),
    );
  }
  return null;
}
