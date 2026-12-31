import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/collection/collection_screen.dart';
import 'package:kolektaku/features/search/search_tab_screen.dart';
import 'package:kolektaku/features/settings/settings_screen.dart';

import '../features/collection/collection_support.dart' as collection;
import '../features/detail/detail_support.dart';
import '../features/search/search_support.dart' as search;
import 'audit_harness.dart';
import 'screens_audit_scene.dart';

void main() {
  testWidgets('search with long titles and side matches', (tester) async {
    await auditScreen(
      tester,
      name: 'cari',
      screen: () => const SearchTabScreen(),
      prepare: (harness) {
        harness.catalog.searchResult = search.page([
          for (var i = 0; i < 6; i++) search.card(i, title: long),
        ]);
        harness.catalog.mangaSearchResult = search.page([
          for (var i = 0; i < 8; i++)
            search.card(50 + i, title: long, format: 'MANGA'),
        ]);
        harness.catalog.novelSearchResult = search.page([
          for (var i = 0; i < 8; i++)
            search.card(70 + i, title: long, format: 'NOVEL'),
        ]);
      },
      after: (tester) async {
        await tester.enterText(find.byType(EditableText), 'kimetsu');
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('the collection with long favourites', (tester) async {
    await auditScreen(
      tester,
      name: 'koleksi',
      screen: () => const CollectionScreen(),
      prepare: (harness) {
        harness.library.favoriteResult = [
          for (var i = 1; i <= 9; i++) collection.favorite(i, title: long),
        ];
      },
    );
  });

  testWidgets('the collection of novels with long highlights', (tester) async {
    await auditScreen(
      tester,
      name: 'koleksi sorotan',
      screen: () => const CollectionScreen(),
      prepare: (harness) {
        for (var i = 1; i <= 4; i++) {
          harness.highlights.seed(
            reference: ref(i),
            chapter: i.toDouble(),
            block: i,
            start: 0,
            quote: '$long. ' * 6,
            title: long,
          );
        }
      },
      after: (tester) async {
        for (final key in ['open-filters', 'kind-novel', 'filter-apply']) {
          final target = find.byKey(Key(key));
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }
      },
    );
  });

  testWidgets('the settings home', (tester) async {
    await auditScreen(
      tester,
      name: 'pengaturan',
      screen: () => const SettingsScreen(),
    );
  });
}
