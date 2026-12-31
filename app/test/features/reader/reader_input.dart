import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const wideScreen = Size(1440, 900);
String counter(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('page-counter'))).data!;

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

var _clock = Duration.zero;

Future<void> wheel(WidgetTester tester, double by) async {
  _clock += const Duration(seconds: 1);
  final mouse = TestPointer(9, PointerDeviceKind.mouse)
    ..hover(const Offset(720, 450));
  await tester.sendEventToBinding(
    mouse.scroll(Offset(0, by), timeStamp: _clock),
  );
  await tester.pump(const Duration(milliseconds: 300));
}
