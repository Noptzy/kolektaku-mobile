import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/gateways/update_gateway.dart';
import '../../platform/apk_installer.dart';
import '../../platform/desktop/desktop_installer.dart';
import '../../platform/device_kind.dart';

final updateGatewayProvider = Provider<UpdateGateway>(
  (ref) => const BridgeUpdateGateway(),
);

final apkInstallerProvider = Provider<ApkInstaller>((ref) => deviceInstaller());

final updatesInPlaceProvider = Provider<bool>(
  (ref) => !onWindows || installedCopy(),
);

final autoDownloadProvider = Provider<bool>(
  (ref) => ref.watch(updatesInPlaceProvider),
);

const releasePage =
    'https://github.com/Noptzy/kolektaku-mobile/releases/latest';

typedef FolderLookup = Future<String> Function();

const _windowsFolder = 'kolektaku-pembaruan';

final updateFolderProvider = Provider<FolderLookup>(
  (ref) => () async {
    final shared = (await getTemporaryDirectory()).path;
    return onWindows ? '$shared\\$_windowsFolder' : shared;
  },
);
