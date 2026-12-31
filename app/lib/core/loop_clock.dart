import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

const _beat = Duration(milliseconds: 16);
const calmPace = 2;

class _SharedBeat {
  static final Set<LoopClock> _awake = {};
  static Timer? _timer;

  static void join(LoopClock clock) {
    _awake.add(clock);
    _timer ??= Timer.periodic(_beat, (_) {
      for (final one in [..._awake]) {
        one._hear();
      }
    });
  }

  static void leave(LoopClock clock) {
    _awake.remove(clock);
    if (_awake.isNotEmpty) return;
    _timer?.cancel();
    _timer = null;
  }
}

class LoopClock extends ChangeNotifier implements ValueListenable<double> {
  LoopClock(this.lap, {this.pace = calmPace, this.sways = false});

  final Duration lap;
  final int pace;
  final bool sways;
  int _beats = 0;
  bool _running = false;

  bool get running => _running;

  @override
  double get value {
    final turns = _beats * _beat.inMicroseconds / lap.inMicroseconds;
    final part = turns % 1;
    if (!sways) return part;
    return turns.floor().isOdd ? 1 - part : part;
  }

  void _hear() {
    _beats++;
    if (_beats % pace == 0) notifyListeners();
  }

  void follow(BuildContext context, {bool wanted = true}) {
    final moves =
        wanted &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (moves == _running) return;
    _running = moves;
    moves ? _SharedBeat.join(this) : _SharedBeat.leave(this);
  }

  void rewind() => _beats = 0;

  @override
  void dispose() {
    _running = false;
    _SharedBeat.leave(this);
    super.dispose();
  }
}
