import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/novel_reader/novel_screen.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../features/novel_reader/novel_harness.dart';
import '../support/real_images.dart';
import '../support/screen_harness.dart';
import '../support/screen_shots.dart';

const _story = [
  'Hujan turun sejak pagi, dan jalan setapak menuju menara sudah berubah '
      'menjadi aliran lumpur. Raka menarik tudung jaketnya lebih rendah, lalu '
      'melangkah lagi.',
  '"Masih jauh?" tanya Mira dari belakang. Suaranya hampir hilang ditelan '
      'angin.',
  'Raka tidak langsung menjawab. Di kejauhan, lampu kecil di puncak menara '
      'menyala, padam, lalu menyala lagi, seperti seseorang sedang mengirim '
      'pesan.',
  'Mereka berteduh di bawah atap warung yang sudah lama ditinggalkan. Di '
      'mejanya ada dua gelas, dan salah satunya masih hangat.',
  'Mira menyentuh gelas itu, lalu menatap Raka. Tidak ada yang perlu '
      'dikatakan. Seseorang baru saja pergi dari tempat ini.',
  'Peta di saku Raka sudah basah dan tintanya luntur. Hanya satu tanda yang '
      'masih terbaca, lingkaran merah tepat di atas menara.',
];

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    for (final paper in ReadingPaperDto.values) {
      testWidgets('novel ${paper.name} di $device', (tester) async {
        final novel = NovelHarness(story: [..._story, ..._story, ..._story]);
        final harness = ScreenHarness();
        harness.settings.stored = harness.settings.stored.copyWith(
          readingPaper: paper,
          readingFace: paper == ReadingPaperDto.cream
              ? ReadingFaceDto.serif
              : ReadingFaceDto.sans,
        );
        await harness.pump(tester, novel.screen(), size: size, settle: false);
        await loadPictures(tester, turns: 20);
        await shoot('$device-novel-${paper.name}');
        if (paper == ReadingPaperDto.cream) {
          await tester.tap(find.byKey(const Key('reader-look')));
          await loadPictures(tester, turns: 14);
          await shoot('$device-novel-opsi');
        }
        expect(find.byType(NovelScreen), findsOneWidget);
        await closeShots(tester);
      });
    }
  });
}
