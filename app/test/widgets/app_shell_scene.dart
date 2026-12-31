import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/app_scope.dart';
import 'package:kolektaku/core/router.dart';
import 'package:kolektaku/core/theme/kolektaku_theme.dart';
import 'package:kolektaku/data/providers/gateway_providers.dart';
import 'package:kolektaku/widgets/floating_dock.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../support/fake_catalog_gateway.dart';
import '../support/fake_library_gateway.dart';
import '../support/fake_settings_gateway.dart';
import '../support/fake_translation_gateway.dart';
import '../support/fake_source_gateway.dart';
import 'dock_support.dart';
import 'widget_harness.dart';

Future<void> open(
  WidgetTester tester, {
  String at = '/beranda',
  Size size = phoneLarge,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    kolektakuScope(
      overrides: [
        catalogGatewayProvider.overrideWithValue(FakeCatalogGateway()),
        libraryGatewayProvider.overrideWithValue(FakeLibraryGateway()),
        sourceGatewayProvider.overrideWithValue(FakeSourceGateway()),
        settingsGatewayProvider.overrideWithValue(FakeSettingsGateway()),
        translationGatewayProvider.overrideWithValue(FakeTranslationGateway()),
      ],
      child: ShadApp.router(
        darkTheme: kolektakuDarkTheme(),
        themeMode: ThemeMode.dark,
        routerConfig: createRouter(initialLocation: at),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder bar(String label) =>
    find.descendant(of: find.byType(FloatingDock), matching: menu(label));

int currentTab(WidgetTester tester) =>
    tester.widget<FloatingDock>(find.byType(FloatingDock)).currentIndex;
