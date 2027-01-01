import 'dart:io';

import '../apk_installer.dart';

const windowsBuild = 'windows-x64';
const installedList = 'pemasangan.txt';
const updateWord = '/perbarui';
const homeKey = 'KOLEKTAKU_DIR';
const _closesWithin = Duration(seconds: 20);

typedef SetupLaunch = Future<void> Function(String setup, String home);

String get _programFolder => File(Platform.resolvedExecutable).parent.path;

bool installedCopy([String? home]) =>
    File('${home ?? _programFolder}${Platform.pathSeparator}$installedList')
        .existsSync();

Future<void> launchSetup(String setup, String home) async {
  await Process.start(
    setup,
    const [updateWord],
    workingDirectory: File(setup).parent.path,
    environment: {homeKey: home},
    mode: ProcessStartMode.detached,
  );
}

class DesktopInstaller implements ApkInstaller {
  const DesktopInstaller({
    this.launch = launchSetup,
    this.closesWithin = _closesWithin,
  });

  final SetupLaunch launch;
  final Duration closesWithin;

  @override
  Future<List<String>> abis() async => const [windowsBuild];

  @override
  Future<void> install(String path) async {
    try {
      await launch(path, _programFolder);
    } on ProcessException catch (error) {
      throw InstallFailure(error.message);
    }
    await Future<void>.delayed(closesWithin);
    throw const InstallFailure('aplikasi tidak tertutup');
  }
}
