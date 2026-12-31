const _longestGuess = Duration(milliseconds: 1500);
const _silenceLimit = Duration(milliseconds: 2500);

class EmbedClock {
  EmbedClock({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  Duration _known = Duration.zero;
  DateTime? _heardAt;
  bool _running = false;

  double _rate = 1;

  bool get running => _running;

  Duration get _silence {
    final heard = _heardAt;
    return heard == null ? Duration.zero : _now().difference(heard);
  }

  Duration get position {
    if (!_running) return _known;
    final silence = _silence;
    return _known + (silence > _longestGuess ? _longestGuess : silence) * _rate;
  }

  bool get stalled => _running && _silence > _silenceLimit;

  bool silentFor(Duration limit) => _running && _silence > limit;

  void run(double rate) {
    _known = position;
    if (_running) _heardAt = _now();
    _rate = rate;
  }

  void hear(Duration at) {
    _known = at;
    _heardAt = _now();
  }

  void start() {
    _heardAt = _now();
    _running = true;
  }

  void rest(Duration at) {
    stop();
    hear(at);
  }

  void stop() {
    _known = position;
    _running = false;
  }
}
