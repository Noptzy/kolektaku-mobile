import 'package:flutter/painting.dart';

import '../src/rust/dto/settings.dart';

typedef PaperTone = ({Color page, Color ink});

const _serifBackups = ['Georgia', 'Noto Serif'];

PaperTone paperTone(ReadingPaperDto paper) => switch (paper) {
  ReadingPaperDto.dark => (
    page: const Color(0xFF110F0B),
    ink: const Color(0xFFEBE7E0),
  ),
  ReadingPaperDto.cream => (
    page: const Color(0xFFEFE3CB),
    ink: const Color(0xFF3A2F1D),
  ),
  ReadingPaperDto.light => (
    page: const Color(0xFFFFFDF8),
    ink: const Color(0xFF23201A),
  ),
};

TextStyle inReadingFace(TextStyle style, ReadingFaceDto face) =>
    face == ReadingFaceDto.sans
    ? style
    : style.copyWith(fontFamily: 'serif', fontFamilyFallback: _serifBackups);
