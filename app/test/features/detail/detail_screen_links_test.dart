import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/links.dart';

import 'detail_opening.dart';
import 'detail_support.dart';

void main() {
  testWidgets('official links sit in the info panel and open outside', (
    tester,
  ) async {
    final opened = await open(
      tester,
      view: catalogView(
        head: detail(
          trailer: const TrailerDto(site: 'youtube', videoId: 'abc123'),
          links: const [
            ExternalLinkDto(
              site: 'Official Site',
              url: 'https://a.test/',
              kind: 'INFO',
            ),
            ExternalLinkDto(
              site: 'Twitter',
              url: 'https://twitter.com/a',
              kind: 'SOCIAL',
            ),
          ],
        ),
      ),
    );
    expect(find.byKey(const Key('trailer-card')), findsOneWidget);
    await scrollTo(tester, find.text('Situs resmi'));
    expect(find.text('X'), findsOneWidget);
    await tester.tap(find.byKey(const Key('link-https://twitter.com/a')));
    await tester.pumpAndSettle();
    expect(opened.opener.opened, ['https://twitter.com/a']);
  });
  testWidgets('links show even when there is no trailer', (tester) async {
    await open(
      tester,
      view: catalogView(
        head: detail(
          links: const [
            ExternalLinkDto(
              site: 'Official Site',
              url: 'https://a.test/',
              kind: 'INFO',
            ),
          ],
        ),
      ),
    );
    expect(find.byKey(const Key('trailer-card')), findsNothing);
    await scrollTo(tester, find.text('Situs resmi'));
    expect(find.text('Situs resmi'), findsOneWidget);
  });
  testWidgets('an unsafe address never becomes a button', (tester) async {
    await open(
      tester,
      view: catalogView(
        head: detail(
          links: const [
            ExternalLinkDto(
              site: 'Bad',
              url: 'javascript:alert(1)',
              kind: 'INFO',
            ),
          ],
        ),
      ),
    );
    expect(find.text('Bad'), findsNothing);
  });
  testWidgets('without links the row stays as it was', (tester) async {
    await open(tester);
    expect(find.text('Situs resmi'), findsNothing);
  });
}
