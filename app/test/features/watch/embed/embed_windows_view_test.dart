import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/embed/embed_windows_view.dart';

const _page = (
  html: '<p></p>',
  allowedHosts: ['pemutar.test'],
  frameScript: 'jalan()',
);

void main() {
  test('the frame script only runs inside allowed hosts', () {
    final script = guardedScript(_page);
    expect(script, contains('["pemutar.test"].includes(location.hostname)'));
    expect(script, contains('jalan()'));
  });

  test('frames may only go to allowed hosts over https', () {
    expect(embedAllows(_page, Uri.parse('https://pemutar.test/a')), isTrue);
    expect(embedAllows(_page, Uri.parse('https://iklan.test/a')), isFalse);
    expect(embedAllows(_page, Uri.parse('http://pemutar.test/a')), isFalse);
  });
}
