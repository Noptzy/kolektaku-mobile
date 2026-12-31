import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/kolektaku_text.dart';
import 'package:kolektaku/widgets/balanced_text.dart';

TextPainter _painter(String text) => TextPainter(
  text: TextSpan(
    text: text,
    style: words(20, 24, color: const Color(0xFFFFFFFF)),
  ),
  textDirection: TextDirection.ltr,
);

void main() {
  test('one line keeps the whole room', () {
    expect(balancedWidth(_painter('Luka'), 400), 400);
  });

  test('two lines share the words without a third', () {
    final painter = _painter('Pertempuran panjang di Trost bagian delapan');
    final width = balancedWidth(painter, 700);
    expect(width, lessThan(700));
    painter.layout(maxWidth: width);
    final lines = painter.computeLineMetrics();
    expect(lines, hasLength(2));
    expect(lines.last.width / lines.first.width, greaterThan(0.6));
  });
}
