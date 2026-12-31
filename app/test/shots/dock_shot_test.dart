import 'package:flutter_test/flutter_test.dart';

import '../support/app_shots.dart';
import '../support/screen_shots.dart';

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    testWidgets('navbar di $device', (tester) async {
      await openWholeApp(tester, at: '/koleksiku', size: size);
      await shoot('$device-navbar');
    });
  });
}
