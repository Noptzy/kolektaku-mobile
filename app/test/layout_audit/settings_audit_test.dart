import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/features/settings/settings_page_screen.dart';
import 'package:kolektaku/features/settings/settings_pages.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../features/settings/settings_support.dart';
import '../support/screen_shots.dart';
import 'audit_harness.dart';

const _windows = [Size(900, 640), Size(1280, 720), Size(1440, 900)];

void main() {
  setUpAll(loadDesignFonts);

  for (final page in SettingsPage.values) {
    testWidgets('the settings page ${page.title}', (tester) async {
      await auditScreen(
        tester,
        name: page.slug,
        sizes: [...phoneSizes, const Size(740, 360), ..._windows],
        screen: () => SettingsPageScreen(slug: page.slug),
        prepare: (harness) {
          stopMotion(tester);
          harness.sources.statuses = [status('a'), status('b')];
          harness.settings.stored = defaultSettings.copyWith(
            subtitleSize: SubtitleSizeDto.huge,
            subtitleBoxOpacity: SubtitleBoxOpacityDto.full,
            comicView: ComicViewDto.double,
            readingSize: ReadingSizeDto.largest,
          );
        },
      );
    });
  }
}
