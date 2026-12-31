import 'dart:convert';
import 'dart:io';

const _names = {
  'Ditambahkan': 'Baru',
  'Diubah': 'Berubah',
  'Diperbaiki': 'Beres',
};
const _kept = 6;
final _head = RegExp(r'^\[(\d[\d.]*)\] — (\d{4}-\d{2}-\d{2})\s+([^#\n][^\n]*)');
final _bullet = RegExp(r'^- (.+)$', multiLine: true);
final _sentenceEnd = RegExp(r'(?<=\.)\s');

String _short(String line) =>
    line.replaceAll('`', '').split(_sentenceEnd).first.trim();

List<Map<String, Object>> releaseNotesFrom(String changelog) {
  final text = changelog.replaceAll('\r\n', '\n');
  return text
      .split(RegExp('^## ', multiLine: true))
      .skip(1)
      .map(_release)
      .nonNulls
      .take(_kept)
      .toList();
}

Map<String, Object>? _release(String block) {
  final head = _head.firstMatch(block);
  if (head == null) return null;
  final parts = [
    for (final part in block.split(RegExp('^### ', multiLine: true)).skip(1))
      if (_names[part.split('\n').first.trim()] case final name?)
        {
          'name': name,
          'items': [
            for (final line in _bullet.allMatches(part)) _short(line[1]!),
          ],
        },
  ];
  return {
    'version': head[1]!,
    'date': head[2]!,
    'summary': head[3]!.trim(),
    'parts': parts,
  };
}

String releaseNotesJson(String changelog) =>
    '${const JsonEncoder.withIndent(' ').convert(releaseNotesFrom(changelog))}\n';

void main() {
  final notes = releaseNotesJson(File('../CHANGELOG.md').readAsStringSync());
  File('assets/releases.json').writeAsStringSync(notes);
}
