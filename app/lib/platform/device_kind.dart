import 'package:flutter/foundation.dart';

import 'apk_installer.dart';
import 'background_checks.dart';
import 'connectivity.dart';
import 'desktop/desktop_connectivity.dart';
import 'desktop/desktop_downloads.dart';
import 'desktop/desktop_installer.dart';
import 'desktop/desktop_media.dart';
import 'desktop/desktop_quiet.dart';
import 'device_media.dart';
import 'download_device.dart';
import 'pip.dart';
import 'shared_image.dart';

bool get onWindows => defaultTargetPlatform == TargetPlatform.windows;

String get deviceName => onWindows ? 'komputer' : 'HP';

String get savedFolder => '${onWindows ? 'Downloads' : 'Movies'}/Kolektaku';

Connectivity deviceConnectivity() =>
    onWindows ? const DesktopConnectivity() : const ChannelConnectivity();

DownloadDevice deviceDownloads() =>
    onWindows ? const DesktopDownloads() : ChannelDownloadDevice();

DeviceMedia deviceMedia() =>
    onWindows ? const DesktopMedia() : const ChannelDeviceMedia();

PipHost devicePip() => onWindows ? const NoPip() : ChannelPipHost();

SharedImages deviceSharedImages() =>
    onWindows ? const NoSharedImages() : const ChannelSharedImages();

ApkInstaller deviceInstaller() =>
    onWindows ? const DesktopInstaller() : const ChannelApkInstaller();

ChecksScheduler deviceScheduler() =>
    onWindows ? const NoScheduler() : const WorkmanagerScheduler();
