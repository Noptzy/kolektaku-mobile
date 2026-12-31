import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/glass_tokens.dart';
import 'package:kolektaku/widgets/toast_place.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'widget_harness.dart';

Future<Rect> _toastAt(WidgetTester tester, Size size) async {
  late BuildContext inside;
  await pumpAtSize(
    tester,
    ToastPlace(
      child: ShadToaster(
        child: Builder(
          builder: (context) {
            inside = context;
            return const SizedBox.expand();
          },
        ),
      ),
    ),
    size: size,
  );
  ShadToaster.of(inside)
      .show(const ShadToast(description: Text('Dihapus dari Koleksi')));
  await tester.pumpAndSettle();
  return tester.getRect(find.byType(ShadToast));
}

Future<void> _close(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('on a phone the message floats above the bar', (tester) async {
    final toast = await _toastAt(tester, phoneLarge);
    final barTop =
        phoneLarge.height - DockMetrics.bottomOffset(0) - DockMetrics.height;
    expect(toast.bottom, lessThanOrEqualTo(barTop));
    await _close(tester);
  });

  testWidgets('on a wide window it keeps its corner', (tester) async {
    const window = Size(1280, 800);
    final toast = await _toastAt(tester, window);
    expect(toast.bottom, greaterThan(window.height - 32));
    await _close(tester);
  });
}
