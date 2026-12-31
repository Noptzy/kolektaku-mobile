import 'package:flutter/painting.dart';

import '../../core/reading_paper.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../src/rust/dto/settings.dart';

const _letters = 68;
const _letterShare = 0.56;

typedef NovelLook = ({
  ReadingSizeDto size,
  ReadingSpacingDto spacing,
  ReadingFaceDto face,
  ReadingPaperDto paper,
});

const plainNovelLook = (
  size: ReadingSizeDto.medium,
  spacing: ReadingSpacingDto.normal,
  face: ReadingFaceDto.sans,
  paper: ReadingPaperDto.dark,
);

NovelLook novelLookOf(SettingsDto now) => (
  size: now.readingSize,
  spacing: now.readingSpacing,
  face: now.readingFace,
  paper: now.readingPaper,
);

double fontSizeOf(ReadingSizeDto size) => switch (size) {
  ReadingSizeDto.smallest => 15,
  ReadingSizeDto.small => 17,
  ReadingSizeDto.medium => 19,
  ReadingSizeDto.large => 22,
  ReadingSizeDto.largest => 25,
};

double lineHeightOf(ReadingSpacingDto spacing) => switch (spacing) {
  ReadingSpacingDto.tight => 1.5,
  ReadingSpacingDto.normal => 1.75,
  ReadingSpacingDto.loose => 2.05,
};

extension NovelLookWays on NovelLook {
  PaperTone get tone => paperTone(paper);

  double get fontSize => fontSizeOf(size);

  double get pageWidth => fontSize * _letters * _letterShare;

  TextStyle get paragraph => inReadingFace(
    words(
      fontSize,
      fontSize * lineHeightOf(spacing),
      spacing: 0.1,
      color: tone.ink,
    ),
    face,
  );

  TextStyle get heading => inReadingFace(
    words(32, 40, weight: 800, spacing: -0.5, color: tone.ink),
    face,
  );
}
