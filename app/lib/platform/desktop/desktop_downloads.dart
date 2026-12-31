import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../download_device.dart';

typedef FolderOf = Future<Directory?> Function();

class DesktopDownloads implements DownloadDevice {
  const DesktopDownloads({this.home = getDownloadsDirectory});

  final FolderOf home;

  @override
  Future<void> keepAlive({
    required bool active,
    String title = '',
    String text = '',
    int progress = -1,
  }) async {}

  @override
  Future<String?> publish(String path) async => null;

  @override
  Future<bool> delete(String target) async {
    try {
      await File(target).delete();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<bool> open(String target, String name) async {
    try {
      return await launchUrl(Uri.file(target));
    } on Object {
      return false;
    }
  }

  @override
  Future<int?> openForReading(String target) async => null;

  @override
  Future<bool> exists(String target) => File(target).exists();

  @override
  Future<String?> folder() async {
    try {
      final base = await home() ?? await getApplicationDocumentsDirectory();
      return Directory.fromUri(base.uri.resolve('Kolektaku')).path;
    } on Object {
      return null;
    }
  }
}
