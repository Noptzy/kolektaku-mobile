import 'dart:ui' show VoidCallback;

typedef HeardVoice = ({String language, bool on});

class SpokenLanguage {
  SpokenLanguage({this.original});

  final Future<String?> Function()? original;
  String? picked;
  VoidCallback? onMissing;
  String? _missed;

  void pick(String? language) {
    picked = language;
    _missed = null;
  }

  Future<String?> originalWithin(Duration patience) =>
      _original().timeout(patience, onTimeout: () => null);

  Future<String?> wanted(List<HeardVoice> heard) async {
    final asked = picked ?? _plain(await _original());
    if (heard.any((one) => one.language == asked)) return asked;
    if (picked != null && heard.isNotEmpty && _missed != picked) {
      _missed = picked;
      onMissing?.call();
    }
    return null;
  }

  Future<String?> _original() async {
    try {
      return await original?.call();
    } on Object {
      return null;
    }
  }

  static String? _plain(String? language) => language == 'cn' ? 'zh' : language;
}
