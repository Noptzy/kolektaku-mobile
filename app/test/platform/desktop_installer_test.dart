import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/platform/apk_installer.dart';
import 'package:kolektaku/platform/desktop/desktop_installer.dart';

void main() {
  test('only a folder made by the installer can be updated in place', () {
    final home = Directory.systemTemp.createTempSync('kolektaku-uji');
    addTearDown(() => home.deleteSync(recursive: true));
    expect(installedCopy(home.path), isFalse);
    File('${home.path}/$installedList').writeAsStringSync('kolektaku.exe');
    expect(installedCopy(home.path), isTrue);
  });

  test('the setup runs for the folder this app lives in', () async {
    final asked = <(String, String)>[];
    final installer = DesktopInstaller(
      launch: (setup, home) async => asked.add((setup, home)),
      closesWithin: Duration.zero,
    );
    await expectLater(
      installer.install('k.exe'),
      throwsA(isA<InstallFailure>()),
    );
    expect(asked, [('k.exe', File(Platform.resolvedExecutable).parent.path)]);
  });

  test('it keeps waiting while the setup closes the app', () async {
    final installer = DesktopInstaller(
      launch: (setup, home) async {},
      closesWithin: const Duration(hours: 1),
    );
    var over = false;
    unawaited(installer.install('k.exe').whenComplete(() => over = true));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(over, isFalse);
  });

  test('a setup that cannot start is reported', () async {
    final installer = DesktopInstaller(
      launch: (setup, home) async =>
          throw ProcessException(setup, const [], 'tidak ditemukan'),
    );
    await expectLater(
      installer.install('k.exe'),
      throwsA(
        isA<InstallFailure>().having(
          (failure) => failure.reason,
          'reason',
          'tidak ditemukan',
        ),
      ),
    );
  });
}
