import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/release_notes.dart';

import '../../../tool/release_notes.dart';

void main() {
  test('the notes in the app match the changelog', () {
    final wanted = releaseNotesJson(File('../CHANGELOG.md').readAsStringSync());
    expect(
      File(releaseNotesAsset).readAsStringSync().replaceAll('\r\n', '\n'),
      wanted,
      reason: 'jalankan: dart run tool/release_notes.dart',
    );
  });

  test('the notes can be read back', () {
    final notes = releaseNotesOf(File(releaseNotesAsset).readAsStringSync());
    expect(notes, isNotEmpty);
    for (final note in notes) {
      expect(note.version, matches(RegExp(r'^\d+\.\d+')));
      expect(note.summary, isNotEmpty);
      for (final part in note.parts) {
        expect(part.name, isIn(['Baru', 'Berubah', 'Beres']));
        expect(part.items, isNotEmpty);
      }
    }
  });

  test('only released versions are taken, one sentence per point', () {
    final notes = releaseNotesFrom('''
## Belum dirilis

- Rahasia.

## [1.2.0] — 2026-01-05

Ringkasannya.

### Ditambahkan

- Pertama. Kedua.

### Lain

- Tidak ikut.
''');
    expect(notes.single, {
      'version': '1.2.0',
      'date': '2026-01-05',
      'summary': 'Ringkasannya.',
      'parts': [
        {
          'name': 'Baru',
          'items': ['Pertama.'],
        },
      ],
    });
    expect(releaseDay('2026-01-05'), '5 Jan 2026');
  });
}
