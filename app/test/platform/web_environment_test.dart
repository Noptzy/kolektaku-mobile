import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/platform/web_environment.dart';

final _page = Uri.parse('https://v1.situs.test/anime/1');

void main() {
  test('a safe address becomes a rule for that host only', () {
    final safe = safeHostOf(_page, '104.21.66.92');
    expect(safe, (host: 'v1.situs.test', address: '104.21.66.92'));
    expect(
      browserArguments(safe),
      endsWith('--host-resolver-rules="MAP v1.situs.test 104.21.66.92"'),
    );
    expect(environmentFolder(safe), 'web-v1.situs.test');
  });

  test('an ipv6 address is put in brackets', () {
    final safe = safeHostOf(_page, '2606:4700::1');
    expect(browserArguments(safe), contains('[2606:4700::1]'));
  });

  test('without a clean address nothing is mapped', () {
    expect(safeHostOf(_page, ''), isNull);
    expect(safeHostOf(_page, '1.1.1.1" --evil'), isNull);
    expect(browserArguments(null), isNot(contains('MAP')));
    expect(environmentFolder(null), 'web');
  });

  test('other systems keep their own web view', () async {
    expect(await webEnvironment(), isNull);
  });
}
