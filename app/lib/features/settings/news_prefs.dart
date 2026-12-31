import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/background_checks.dart';
import '../../platform/background_prefs.dart';
import '../../platform/notifier.dart' as device;
import '../../src/rust/api/follow.dart' as follow;
import '../../src/rust/dto/follow.dart';
import '../notifications/notification_prefs.dart';
import '../notifications/permission_flow.dart';

class NewsPrefs {
  const NewsPrefs({
    this.hours = defaultBackgroundHours,
    this.notify = false,
    this.prepares = true,
    this.cellular = false,
  });

  final int hours;
  final bool notify;
  final bool prepares;
  final bool cellular;

  bool get idle => hours == backgroundOff;
}

typedef FollowCheck = Future<List<UpdateEventDto>> Function();

final deviceNotifierProvider = Provider<device.Notifier>(
  (ref) => device.LocalNotifier(),
);

final followCheckProvider = Provider<FollowCheck>(
  (ref) => follow.checkFollowedUpdates,
);

class NewsPrefsController extends AsyncNotifier<NewsPrefs> {
  device.Notifier get _device => ref.read(deviceNotifierProvider);

  @override
  Future<NewsPrefs> build() => _read();

  Future<NewsPrefs> _read() async {
    final hours = await BackgroundPrefs.hours();
    final prepares = await BackgroundPrefs.prepares();
    final cellular = await BackgroundPrefs.cellular();
    return NewsPrefs(
      hours: hours,
      notify: await NotificationPrefs.enabled() && await _permitted(),
      prepares: prepares,
      cellular: cellular,
    );
  }

  Future<bool> _permitted() async {
    try {
      await _device.init();
      return await _device.isPermitted();
    } on Object {
      return false;
    }
  }

  Future<void> _apply(Future<void> Function() change) async {
    await change();
    await scheduleBackground();
    state = AsyncData(await _read());
  }

  Future<void> setHours(int hours) =>
      _apply(() => BackgroundPrefs.setHours(hours));

  Future<void> setPrepares(bool on) =>
      _apply(() => BackgroundPrefs.setPrepares(on));

  Future<void> setCellular(bool on) =>
      _apply(() => BackgroundPrefs.setCellular(on));

  Future<bool> setNotify(bool on) async {
    await _apply(
      () => on
          ? turnOnNotifications(_device)
          : NotificationPrefs.setEnabled(false),
    );
    return !on || (state.value?.notify ?? false);
  }

  Future<bool> allowed() async =>
      await _permitted() || await _device.requestPermission();
}

final newsPrefsProvider =
    AsyncNotifierProvider.autoDispose<NewsPrefsController, NewsPrefs>(
      NewsPrefsController.new,
    );

String hoursLabel(int hours) =>
    hours == backgroundOff ? 'Mati' : 'Setiap $hours jam';

String newsSummary(NewsPrefs? prefs, {required bool offline}) {
  if (prefs == null) return '';
  if (offline || prefs.idle) return 'Mati';
  final network = prefs.cellular ? 'Wi-Fi dan seluler' : 'Wi-Fi saja';
  return '${hoursLabel(prefs.hours)} · $network';
}
