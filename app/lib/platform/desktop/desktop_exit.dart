import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';

import '../device_kind.dart';
import '../web_environment.dart';

const _patience = Duration(seconds: 3);
const _settle = Duration(milliseconds: 200);

typedef Leave = Future<void> Function();

Future<void> leaveApp() async {
  runApp(const ColoredBox(color: Color(0xFF000000)));
  await WidgetsBinding.instance.endOfFrame;
  await Future<void>.delayed(_settle);
  await closeWebEnvironment();
}

AppLifecycleListener? tidyExit({Leave leave = leaveApp}) {
  if (!onWindows) return null;
  return AppLifecycleListener(
    onExitRequested: () async {
      try {
        await leave().timeout(_patience);
      } on Object {
        return AppExitResponse.exit;
      }
      return AppExitResponse.exit;
    },
  );
}
