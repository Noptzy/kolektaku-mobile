const _oneStep = Duration(seconds: 2);

class EmbedMotion {
  Duration? _last;
  bool held = false;

  bool advances(Duration at) {
    final last = _last;
    _last = at;
    if (held || last == null) return false;
    return at > last && at - last < _oneStep;
  }
}
