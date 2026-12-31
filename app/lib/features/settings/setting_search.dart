import 'setting_id.dart';
import 'setting_words.dart';
import 'settings_pages.dart';

const _marks = {
  'á': 'a',
  'à': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ë': 'e',
  'í': 'i',
  'ó': 'o',
  'ö': 'o',
  'ú': 'u',
  'ü': 'u',
};

const offlineWords = 'mode offline internet hemat kuota jaringan';
const supportWords = 'dukung developer saweria donasi traktir';
const releaseWords =
    'catatan rilis versi pembaruan update baru tentang aplikasi';

String _plain(String text) =>
    text.toLowerCase().split('').map((one) => _marks[one] ?? one).join();

List<String> _wordsOf(String typed) => [
  for (final word in _plain(typed).split(RegExp(r'\s+')))
    if (word.isNotEmpty) word,
];

bool wordsMatch(String typed, String known) {
  final asked = _wordsOf(typed);
  return asked.isNotEmpty && asked.every(known.contains);
}

String settingTrail(SettingId id) => [id.page.title, ?id.group].join(' · ');

List<SettingId> findSettings(String typed) {
  final asked = _wordsOf(typed);
  if (asked.isEmpty) return const [];
  final ranked = <(int, SettingId)>[];
  for (final id in SettingId.values) {
    if (!SettingsPage.shown.contains(id.page)) continue;
    final title = _plain('${id.title} ${id.group ?? ''}');
    final all = '$title ${_plain('${id.page.title} ${settingWords[id]!}')}';
    if (!asked.every(all.contains)) continue;
    ranked.add((asked.where(title.contains).length, id));
  }
  final order = [for (final (index, _) in ranked.indexed) index]
    ..sort((one, two) {
      final fit = ranked[two].$1.compareTo(ranked[one].$1);
      return fit != 0 ? fit : one.compareTo(two);
    });
  return [for (final index in order) ranked[index].$2];
}
