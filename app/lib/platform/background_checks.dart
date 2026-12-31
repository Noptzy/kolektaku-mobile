import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../data/core_session.dart';
import '../features/notifications/app_update_notice.dart';
import '../features/notifications/notification_prefs.dart';
import '../src/rust/api/follow.dart' as follow;
import '../src/rust/frb_generated.dart';
import 'background_prefs.dart';
import 'background_work.dart';
import 'device_kind.dart';
import 'notifier.dart';

const _uniqueName = 'kolektaku-background';
const _taskName = 'kolektaku.background';
const _oldUniqueName = 'kolektaku-followed-check';
const prepareBudgetSecs = 480;

Future<void> _notifyFollowed(Notifier shown) async {
  try {
    await shown.showEvents(await follow.checkFollowedUpdates());
  } on Object {
    return;
  }
}

Future<void> _prepare(BackgroundWork work) async {
  try {
    await work.prepare(prepareBudgetSecs);
    await keepFirstScreenCovers(work);
  } on Object {
    return;
  }
}

Future<bool> runBackgroundRound({
  Notifier? notifier,
  BackgroundWork work = const CoreBackgroundWork(),
  bool startEngine = true,
}) async {
  if (startEngine) {
    WidgetsFlutterBinding.ensureInitialized();
    await RustLib.init();
    await startCore();
  }
  if (await work.offlineMode()) return true;
  final shown = notifier ?? LocalNotifier();
  final notifies = await NotificationPrefs.enabled();
  if (notifies) {
    await shown.init();
    await _notifyFollowed(shown);
  }
  if (await BackgroundPrefs.prepares()) await _prepare(work);
  if (notifies) await announceNewVersion(shown);
  return true;
}

@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, input) => runBackgroundRound());
}

abstract interface class ChecksScheduler {
  Future<void> schedule(int hours, {required bool cellular});

  Future<void> cancel();
}

class WorkmanagerScheduler implements ChecksScheduler {
  const WorkmanagerScheduler();

  @override
  Future<void> schedule(int hours, {required bool cellular}) async {
    await Workmanager().initialize(backgroundDispatcher);
    await Workmanager().cancelByUniqueName(_oldUniqueName);
    await Workmanager().registerPeriodicTask(
      _uniqueName,
      _taskName,
      frequency: Duration(hours: hours),
      constraints: Constraints(
        networkType: cellular ? NetworkType.connected : NetworkType.unmetered,
        requiresBatteryNotLow: true,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  @override
  Future<void> cancel() async {
    await Workmanager().initialize(backgroundDispatcher);
    await Workmanager().cancelByUniqueName(_oldUniqueName);
    await Workmanager().cancelByUniqueName(_uniqueName);
  }
}

ChecksScheduler checksScheduler = deviceScheduler();

Future<void> scheduleBackground() async {
  final hours = await BackgroundPrefs.hours();
  final needed =
      await NotificationPrefs.enabled() || await BackgroundPrefs.prepares();
  if (hours == backgroundOff || !needed) return checksScheduler.cancel();
  await checksScheduler.schedule(
    hours,
    cellular: await BackgroundPrefs.cellular(),
  );
}
