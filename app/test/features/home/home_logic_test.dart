import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/dev/gallery/sample_media.dart';
import 'package:kolektaku/features/home/home_sections.dart';
import 'package:kolektaku/features/home/resume_card.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

HomeDto home() => HomeDto(
  sections: [
    HomeSectionDto(id: 'trending', cards: sampleCards(12)),
    HomeSectionDto(id: 'popular', cards: sampleCards(3)),
  ],
  notices: const [],
);

ProgressDto progress({
  MediaKindDto kind = MediaKindDto.anime,
  double unit = 5,
  double position = 300,
  double length = 1200,
}) => ProgressDto(
  reference: sampleCard(9).reference,
  kind: kind,
  unitNumber: unit,
  title: 'Judul',
  position: position,
  length: length,
  updatedAtSecs: BigInt.zero,
  completed: false,
);

void main() {
  group('sections', () {
    test('a missing section is empty', () {
      expect(cardsOf(home(), 'seasonal'), isEmpty);
      expect(cardsOf(home(), 'popular').length, 3);
    });
  });

  group('resume cards', () {
    test('whole unit numbers have no decimals', () {
      expect(unitText(5), '5');
      expect(unitText(5.5), '5.5');
    });

    test('the meta names the unit by kind', () {
      expect(resumeMeta(MediaKindDto.anime, 5), 'Episode 5');
      expect(resumeMeta(MediaKindDto.manga, 12), 'Chapter 12');
    });

    test('progress is the watched fraction and never passes one', () {
      expect(resumeFraction(progress(position: 300, length: 1200)), 0.25);
      expect(resumeFraction(progress(position: 2000, length: 1200)), 1);
      expect(resumeFraction(progress(length: 0)), isNull);
    });
  });
}
