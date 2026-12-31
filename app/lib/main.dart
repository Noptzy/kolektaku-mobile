import 'package:flutter/widgets.dart';
import 'package:kolektaku/src/rust/frb_generated.dart';

import 'app.dart';
import 'app_scope.dart';
import 'data/core_session.dart';
import 'features/notifications/notification_boot.dart';
import 'features/splash/kolektaku_boot.dart';
import 'features/welcome/welcome_gate.dart';
import 'features/welcome/welcome_providers.dart';
import 'platform/desktop/desktop_exit.dart';

Future<void> prepareCore() async {
  await RustLib.init();
  await startCore();
  await setUpNotifications();
  await welcomeGate.load(defaultWelcomeStore);
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  tidyExit();
  runApp(
    KolektakuBoot(
      init: prepareCore,
      app: (context) => kolektakuScope(child: const KolektakuApp()),
    ),
  );
}
