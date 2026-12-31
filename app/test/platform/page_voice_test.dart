import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/platform/desktop/page_voice.dart';
import 'package:kolektaku/platform/trailer_embed.dart';

void main() {
  final voice = PageVoice(mark: 'tanda:');

  String said(String text) => jsonEncode(text);

  test('a page is given its voice before anything else runs', () {
    final page = voice.dress('<!doctype html><html><head><title>');
    expect(page, startsWith('<!doctype html><html><head><script>'));
    expect(page, endsWith('</script><title>'));
    expect(page, contains('"tanda:"'));
  });

  test('the trailer page can be dressed', () {
    final html = trailerPageHtml('youtube', 'abcdefghijk')!;
    expect(voice.dress(html), contains('callHandler = '));
  });

  test('what the page says arrives with its name and values', () {
    final call = voice.hear(said('tanda:["embed",["time",12.5,1440]]'))!;
    expect(call.name, 'embed');
    expect(call.arguments, ['time', 12.5, 1440]);
  });

  test('lines with quotes and new lines survive the trip', () {
    final lines = [
      [1, 2, 'Dia bilang "halo"\nlalu pergi'],
    ];
    final text =
        'tanda:${jsonEncode([
          'embed',
          ['lines', 'Indonesian', lines],
        ])}';
    expect(voice.hear(said(text))!.arguments, ['lines', 'Indonesian', lines]);
  });

  test('other messages and broken ones are ignored', () {
    expect(voice.hear(said('halo')), isNull);
    expect(voice.hear(said('palsu tanda:["embed",[]]')), isNull);
    expect(voice.hear(said('tanda:bukan json')), isNull);
    expect(voice.hear(said('tanda:{"name":"embed"}')), isNull);
    expect(voice.hear('tanda:["embed",[]]'), isNull);
  });

  test('every view has a mark that cannot be guessed', () {
    expect(PageVoice().mark, isNot(PageVoice().mark));
    expect(PageVoice().mark.length, greaterThan(24));
  });
}
