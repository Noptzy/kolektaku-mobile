import 'dart:async';

const offlinePatience = Duration(seconds: 3);

Stream<bool> steadySignal(
  Stream<bool> source, {
  Duration patience = offlinePatience,
}) {
  Timer? doubt;
  StreamSubscription<bool>? heard;
  late final StreamController<bool> out;
  out = StreamController(
    onListen: () => heard = source.listen((online) {
      if (online) {
        doubt?.cancel();
        doubt = null;
        out.add(true);
      } else {
        doubt ??= Timer(patience, () => out.add(false));
      }
    }, onError: out.addError),
    onCancel: () {
      doubt?.cancel();
      return heard?.cancel();
    },
  );
  return out.stream;
}
