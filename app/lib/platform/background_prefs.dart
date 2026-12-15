import '../features/notifications/notification_prefs.dart';

const backgroundHoursKey = 'background.hours';
const prepareKey = 'background.prepare';
const cellularKey = 'background.cellular';
const backgroundOff = 0;
const backgroundHourChoices = [backgroundOff, 1, 2, 3, 6, 12];
const defaultBackgroundHours = 3;

int backgroundHoursFrom(String? stored, String? oldNotifyHours) {
  final parsed = int.tryParse(stored ?? '');
  if (parsed != null && backgroundHourChoices.contains(parsed)) return parsed;
  if (stored == null && oldNotifyHours != null) {
    return hoursFrom(oldNotifyHours);
  }
  return defaultBackgroundHours;
}

abstract final class BackgroundPrefs {
  static PrefsStore get store => NotificationPrefs.store;

  static Future<int> hours() async => backgroundHoursFrom(
    await store.read(backgroundHoursKey),
    await store.read(hoursKey),
  );

  static Future<void> setHours(int value) =>
      store.write(backgroundHoursKey, '$value');

  static Future<bool> prepares() async => await store.read(prepareKey) != '0';

  static Future<void> setPrepares(bool value) =>
      store.write(prepareKey, value ? '1' : '0');

  static Future<bool> cellular() async => await store.read(cellularKey) == '1';

  static Future<void> setCellular(bool value) =>
      store.write(cellularKey, value ? '1' : '0');
}
