import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/about_section.dart';
import 'package:kolektaku/features/settings/catalog_key_section.dart';
import 'package:kolektaku/features/settings/tmdb_credit.dart';

import '../../support/screen_harness.dart';

void main() {
  for (final page in const [AboutSection(), CatalogKeySection()]) {
    testWidgets('${page.runtimeType} shows the logo with its notice', (
      tester,
    ) async {
      await ScreenHarness().pump(tester, SingleChildScrollView(child: page));
      final credit = find.byType(TmdbCredit);
      expect(credit, findsOneWidget);
      expect(find.bySemanticsLabel('Logo TMDB'), findsOneWidget);
      expect(find.textContaining('not endorsed, certified'), findsOneWidget);
      expect(find.textContaining('JustWatch'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
