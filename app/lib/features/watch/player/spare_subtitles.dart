import 'dart:async';

import '../../../src/rust/dto/stream_extras.dart';
import 'subtitle_offer.dart';

typedef SpareSubtitles = Future<List<SubtitleDto>> Function();

const spareWait = Duration(seconds: 6);

class SpareTurn {
  SpareTurn(this.offer, {required this.onChanged});

  final SubtitleOffer offer;
  final void Function() onChanged;
  Completer<void>? _heard;
  Timer? _limit;

  Future<void> start(SpareSubtitles? ask) async {
    stop();
    if (ask == null) return;
    final heard = _heard = Completer<void>();
    _limit = Timer(spareWait, _go);
    final List<SubtitleDto> found;
    try {
      found = await ask();
    } on Object {
      return;
    }
    await heard.future;
    if (_heard != heard || found.isEmpty) return;
    offer.useSpare(found);
    onChanged();
  }

  void hearLive(List<SubtitleDto> found) {
    offer.useLive(found);
    if (found.isNotEmpty) _go();
    onChanged();
  }

  void _go() {
    _limit?.cancel();
    final heard = _heard;
    if (heard != null && !heard.isCompleted) heard.complete();
  }

  void stop() {
    _limit?.cancel();
    _heard = null;
  }
}
