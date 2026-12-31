import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/picture_size.dart';
import 'desktop/desktop_downloads.dart';
import 'device_kind.dart';
import 'download_device.dart';

typedef PictureFetch = Future<File> Function(String url);

abstract interface class PictureSaver {
  Future<bool> save(String url, {required String name});
}

const _kinds = {'jpg', 'jpeg', 'png', 'webp', 'avif', 'gif'};
final _forbidden = RegExp(r'[\\/:*?"<>|\x00-\x1F]');
const _longestName = 90;

String pictureFileName(String url, String name) {
  final last = Uri.tryParse(url)?.pathSegments.lastOrNull ?? '';
  final ending = last.split('.').last.toLowerCase();
  final kind = _kinds.contains(ending) ? ending : 'jpg';
  final plain = name
      .replaceAll(_forbidden, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final short = plain.length > _longestName
      ? plain.substring(0, _longestName).trim()
      : plain;
  return '${short.isEmpty ? 'Gambar' : short}.$kind';
}

Future<File> _fetch(String url) =>
    CachedNetworkImageProvider.defaultCacheManager.getSingleFile(url);

class DevicePictureSaver implements PictureSaver {
  const DevicePictureSaver({required this.keep, this.fetch = _fetch});

  final Future<bool> Function(File picture, String name) keep;
  final PictureFetch fetch;

  @override
  Future<bool> save(String url, {required String name}) async {
    for (final wanted in {pictureAt(url, 'original'), url}) {
      try {
        final picture = await fetch(wanted);
        return await keep(picture, pictureFileName(wanted, name));
      } on Object {
        continue;
      }
    }
    return false;
  }
}

Future<bool> keepInGallery(File picture, String name) async {
  const channel = MethodChannel(ChannelDownloadDevice.channelName);
  final place = await channel.invokeMethod<String>('savePicture', {
    'path': picture.path,
    'name': name,
  });
  return place != null;
}

Future<bool> keepInDownloads(
  File picture,
  String name, {
  DesktopDownloads downloads = const DesktopDownloads(),
}) async {
  final folder = await downloads.folder();
  if (folder == null) return false;
  await Directory(folder).create(recursive: true);
  final dot = name.lastIndexOf('.');
  var target = File('$folder${Platform.pathSeparator}$name');
  for (var copy = 2; await target.exists(); copy++) {
    final next = '${name.substring(0, dot)} ($copy)${name.substring(dot)}';
    target = File('$folder${Platform.pathSeparator}$next');
  }
  await picture.copy(target.path);
  return true;
}

final pictureSaverProvider = Provider<PictureSaver>(
  (ref) =>
      DevicePictureSaver(keep: onWindows ? keepInDownloads : keepInGallery),
);
