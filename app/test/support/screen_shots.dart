import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const shotSizes = {'hp': Size(390, 844), 'desktop': Size(1440, 900)};

const _fonts = {
  'Roboto Flex': 'assets/fonts/RobotoFlex.ttf',
  'KolektakuIcons': 'assets/fonts/KolektakuIcons.ttf',
  'packages/lucide_icons_flutter/Lucide':
      'packages/lucide_icons_flutter/assets/lucide.ttf',
};

Future<void> loadDesignFonts() async {
  for (final MapEntry(key: family, value: file) in _fonts.entries) {
    await (FontLoader(family)..addFont(rootBundle.load(file))).load();
  }
}

Future<void> shoot(String name, {int page = 1}) async {
  if (!autoUpdateGoldenFiles) return;
  await expectLater(
    find.byType(ShadApp),
    matchesGoldenFile('../../../tasks/bahan/layar-flutter/$name-$page.png'),
  );
}
