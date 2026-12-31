import 'dart:async';

const triesBeforeEnglish = 3;
const _waits = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
  Duration(seconds: 8),
  Duration(seconds: 15),
];
const _returnWaits = [
  Duration(seconds: 8),
  Duration(seconds: 15),
  Duration(seconds: 30),
  Duration(seconds: 60),
];
const _shortestPause = Duration(seconds: 20);
const _longestPause = Duration(minutes: 10);

Duration fetchWait(int tries) =>
    _waits[tries < _waits.length ? tries : _waits.length - 1];

Duration? returnWait(int tries) =>
    tries < _returnWaits.length ? _returnWaits[tries] : null;

Duration translationWait(BigInt? retryAtSecs, DateTime now) {
  if (retryAtSecs == null) return _shortestPause;
  final at = DateTime.fromMillisecondsSinceEpoch(retryAtSecs.toInt() * 1000);
  final wait = at.difference(now) + const Duration(seconds: 1);
  if (wait < _shortestPause) return _shortestPause;
  return wait > _longestPause ? _longestPause : wait;
}

class SubtitleRetry {
  Timer? _timer;
  int tries = 0;

  void after(Duration wait, void Function() run) {
    tries++;
    _timer?.cancel();
    _timer = Timer(wait, run);
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    tries = 0;
  }
}
