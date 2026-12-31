import 'dart:math' as math;

const introEnd = 4.0;
const talkEnd = 12.0;
const loopEnd = 15.5;
const _secondLine = 8.5;
const _rushStart = 0.9;
const _rushSpeed = 14.0;

const indonesianLines = [
  'Kamu yakin mau ikut?',
  'Aku pasti kembali sebelum matahari terbit.',
  'Kalau begitu, kita berangkat.',
];
const englishLines = [
  'Are you sure you want to come?',
  "I'll be back before sunrise.",
  "Then let's get going.",
];

enum WatchPart { intro, talk, end }

class WatchMoment {
  const WatchMoment(this.at, {required this.skips});

  final double at;
  final bool skips;

  WatchPart get part => at < introEnd
      ? WatchPart.intro
      : at < talkEnd
      ? WatchPart.talk
      : WatchPart.end;

  bool get rushing => skips && at > _rushStart && at < introEnd;

  int get line => at < introEnd ? 0 : (at < _secondLine ? 1 : 2);

  double get played => math.min(1, at / talkEnd);

  int get secondsLeft => math.max(1, (loopEnd - at).ceil());

  double after(double seconds) {
    final next = at + seconds * (rushing ? _rushSpeed : 1);
    return next >= loopEnd ? 0 : next;
  }
}
