import 'package:flutter/widgets.dart';

import '../../../core/reading_paper.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../src/rust/dto/settings.dart';

const _story = [
  'Hujan baru saja berhenti ketika kereta terakhir masuk ke peron. Ia '
      'melipat payungnya, lalu menghitung lampu yang masih menyala di '
      'seberang rel.',
  '“Kamu terlambat,” kata seseorang di belakangnya.',
  'Ia tidak menoleh. Suara itu sudah ia kenal jauh sebelum kota ini punya '
      'nama.',
];

double _sizeOf(ReadingSizeDto size, {required bool roomy}) => switch (size) {
  ReadingSizeDto.smallest => roomy ? 14 : 12,
  ReadingSizeDto.small => roomy ? 16 : 13.5,
  ReadingSizeDto.medium => roomy ? 18 : 15,
  ReadingSizeDto.large => roomy ? 21 : 18,
  ReadingSizeDto.largest => roomy ? 25 : 21,
};

double _lineOf(ReadingSpacingDto spacing) => switch (spacing) {
  ReadingSpacingDto.tight => 1.35,
  ReadingSpacingDto.normal => 1.6,
  ReadingSpacingDto.loose => 1.95,
};

class NovelPaper extends StatelessWidget {
  const NovelPaper({super.key, required this.settings, required this.roomy});

  final SettingsDto settings;
  final bool roomy;

  @override
  Widget build(BuildContext context) {
    final tone = paperTone(settings.readingPaper);
    final size = _sizeOf(settings.readingSize, roomy: roomy);
    final style = inReadingFace(
      words(size, size * _lineOf(settings.readingSpacing), color: tone.ink),
      settings.readingFace,
    );
    return AnimatedContainer(
      duration: Motion.regular,
      color: tone.page,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Padding(
            padding: roomy
                ? const EdgeInsets.symmetric(horizontal: 36, vertical: 32)
                : const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            child: AnimatedDefaultTextStyle(
              duration: Motion.regular,
              curve: Motion.out,
              style: style,
              child: MediaQuery.withNoTextScaling(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: size * 0.6,
                  children: [for (final part in _story) Text(part)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
