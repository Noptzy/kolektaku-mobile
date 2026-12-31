import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/kolektaku_theme.dart';
import 'package:kolektaku/features/detail/source_sheet.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _link = SourceLinkDto(
  source: 'a',
  sourceName: 'A',
  item: 'x',
  confidence: 1,
  unitCount: 232,
  manual: false,
  needsHint: false,
  variants: [],
);

void main() {
  for (final (kind, noun) in [
    (MediaKindDto.anime, 'episode'),
    (MediaKindDto.manga, 'chapter'),
    (MediaKindDto.novel, 'chapter'),
  ]) {
    testWidgets('the sheet counts a ${kind.name} in ${noun}s', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: ShadApp(
            theme: kolektakuDarkTheme(),
            home: Builder(
              builder: (context) => GestureDetector(
                onTap: () => showSourceSheet(
                  context,
                  kind: kind,
                  links: const [_link],
                  current: 'a',
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('232 $noun · kecocokan 100%'), findsOne);
      expect(
        find.text('Daftar $noun mengikuti sumber yang dipilih.'),
        findsOne,
      );
    });
  }
}
