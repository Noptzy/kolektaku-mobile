import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/back_keys.dart';

import 'widget_harness.dart';

void main() {
  testWidgets('escape and the mouse back button go back', (tester) async {
    var backs = 0;
    await pumpAtSize(
      tester,
      BackKeys(
        onBack: () async {
          backs++;
          return true;
        },
        child: const Focus(autofocus: true, child: SizedBox.expand()),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(backs, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    expect(backs, 1);
    await tester.tapAt(const Offset(50, 50), buttons: kBackMouseButton);
    expect(backs, 2);
  });
}
