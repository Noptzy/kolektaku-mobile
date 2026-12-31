import 'dart:convert';
import 'dart:math';

typedef PageCall = ({String name, List<Object?> arguments});

const _head = '<head>';
const _markBytes = 18;

String _freshMark() {
  final random = Random.secure();
  final bytes = [for (var i = 0; i < _markBytes; i++) random.nextInt(256)];
  return 'kolektaku:${base64Url.encode(bytes)}:';
}

class PageVoice {
  PageVoice({String? mark}) : mark = mark ?? _freshMark();

  final String mark;

  String get _script =>
      '(() => {'
      'const say = console.debug.bind(console);'
      'const bridge = window.flutter_inappwebview || {};'
      'bridge.callHandler = (name, ...values) => {'
      'say(${jsonEncode(mark)} + JSON.stringify([name, values]));'
      'return Promise.resolve(null);'
      '};'
      'window.flutter_inappwebview = bridge;'
      '})();';

  String dress(String html) {
    final at = html.indexOf(_head);
    if (at < 0) throw ArgumentError.value(html, 'html', 'has no head');
    final start = at + _head.length;
    return '${html.substring(0, start)}<script>$_script</script>'
        '${html.substring(start)}';
  }

  PageCall? hear(String message) {
    if (!message.contains(mark)) return null;
    try {
      final said = jsonDecode(message);
      if (said is! String || !said.startsWith(mark)) return null;
      final call = jsonDecode(said.substring(mark.length));
      return switch (call) {
        [final String name, final List<Object?> values] => (
          name: name,
          arguments: values,
        ),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }
}
