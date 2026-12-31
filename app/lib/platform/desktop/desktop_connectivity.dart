import '../connectivity.dart';
import '../steady_signal.dart';
import 'desktop_window.dart';

const onlineCheckEvery = Duration(seconds: 5);

class DesktopConnectivity implements Connectivity {
  const DesktopConnectivity({this.window = const DesktopWindow()});

  final DesktopWindow window;

  Stream<bool> _ask() async* {
    while (true) {
      yield await window.isOnline();
      await Future<void>.delayed(onlineCheckEvery);
    }
  }

  @override
  Stream<bool> watch() =>
      steadySignal(_ask().handleError((Object _) {})).distinct();
}
