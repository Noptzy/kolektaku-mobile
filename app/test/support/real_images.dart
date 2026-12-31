import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _store = MethodChannel('plugins.flutter.io/path_provider');
const _turn = Duration(milliseconds: 60);
const _prefix = 'kolektaku-shots-';
const _stale = Duration(hours: 1);

Directory? _notes;

void _clearStaleNotes() {
  final limit = DateTime.now().subtract(_stale);
  for (final old in Directory.systemTemp.listSync().whereType<Directory>()) {
    if (!old.path.split(Platform.pathSeparator).last.startsWith(_prefix)) {
      continue;
    }
    if (old.statSync().modified.isBefore(limit)) {
      old.deleteSync(recursive: true);
    }
  }
}

Directory _notesFrom(Directory shared) {
  _clearStaleNotes();
  final own = Directory.systemTemp.createTempSync(_prefix);
  for (final note in shared.listSync().whereType<File>()) {
    if (note.path.endsWith('.tmp')) continue;
    note.copySync('${own.path}/${note.uri.pathSegments.last}');
  }
  return own;
}

void _keepNotes(Directory own, Directory shared) {
  for (final note in own.listSync().whereType<File>()) {
    if (!note.path.endsWith('.json')) continue;
    final kept = File('${shared.path}/${note.uri.pathSegments.last}');
    if (kept.existsSync() && kept.lengthSync() >= note.lengthSync()) continue;
    try {
      note.copySync('${kept.path}.$pid.tmp').renameSync(kept.path);
    } on FileSystemException {
      continue;
    }
  }
}

void useRealImages(String folder) {
  final pictures = Directory(folder)..createSync(recursive: true);
  final notes = _notes ??= _notesFrom(pictures);
  addTearDown(() => _keepNotes(notes, pictures));
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        _store,
        (call) async => call.method == 'getTemporaryDirectory'
            ? pictures.absolute.path
            : notes.path,
      );
}

Future<void> loadPictures(WidgetTester tester, {int turns = 60}) async {
  for (var turn = 0; turn < turns; turn++) {
    await tester.runAsync(() => Future<void>.delayed(_turn));
    await tester.pump(const Duration(milliseconds: 40));
  }
}

Future<void> closeShots(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 1));
}
