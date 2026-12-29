const retryWait = Duration(seconds: 3);
const waitingNotice = 'Menunggu data torrent…';
const tryingNotice = 'Sumber belum merespons, masih dicoba lagi…';

const _patientWaits = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
  Duration(seconds: 5),
  Duration(seconds: 5),
  Duration(seconds: 5),
  Duration(seconds: 5),
  Duration(seconds: 5),
];

class RetryPlan {
  const RetryPlan({
    required this.waits,
    this.endless = false,
    this.onlyOnceWatched = false,
    this.noticeUntilPlaying = false,
    this.notice,
  });

  static const once = RetryPlan(waits: [Duration.zero]);

  static const torrent = RetryPlan(
    waits: [retryWait],
    endless: true,
    notice: waitingNotice,
  );

  static const patient = RetryPlan(
    waits: _patientWaits,
    noticeUntilPlaying: true,
    notice: tryingNotice,
  );

  static const brief = RetryPlan(
    waits: [Duration(seconds: 1)],
    onlyOnceWatched: true,
    noticeUntilPlaying: true,
    notice: tryingNotice,
  );

  final List<Duration> waits;
  final bool endless;
  final bool onlyOnceWatched;
  final bool noticeUntilPlaying;
  final String? notice;

  Duration? waitBefore(int attempt, {required bool watched}) {
    if (onlyOnceWatched && !watched) return null;
    if (attempt < waits.length) return waits[attempt];
    return endless ? waits.last : null;
  }
}
