import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

import 'device_kind.dart';

const _arguments =
    '--autoplay-policy=no-user-gesture-required '
    '--disable-site-isolation-trials '
    '--disable-features=IsolateOrigins,site-per-process';

typedef SafeHost = ({String host, String address});

final Map<SafeHost?, Future<WebViewEnvironment?>> _opened = {};
final _plainAddress = RegExp(r'^[0-9a-fA-F.:]+$');
final _plainHost = RegExp(r'^[a-z0-9.-]+$');

SafeHost? safeHostOf(Uri page, String address) =>
    _plainAddress.hasMatch(address) && _plainHost.hasMatch(page.host)
    ? (host: page.host, address: address)
    : null;

String browserArguments(SafeHost? safe) {
  if (safe == null) return _arguments;
  final address = safe.address.contains(':')
      ? '[${safe.address}]'
      : safe.address;
  return '$_arguments --host-resolver-rules="MAP ${safe.host} $address"';
}

String environmentFolder(SafeHost? safe) =>
    safe == null ? 'web' : 'web-${safe.host}';

Future<WebViewEnvironment?> webEnvironment([SafeHost? safe]) {
  if (!onWindows) return Future.value();
  return _opened.putIfAbsent(safe, () => _open(safe));
}

Future<WebViewEnvironment?> _open(SafeHost? safe) async {
  try {
    final home = await getApplicationSupportDirectory();
    return await WebViewEnvironment.create(
      settings: WebViewEnvironmentSettings(
        userDataFolder: home.uri.resolve(environmentFolder(safe)).toFilePath(),
        additionalBrowserArguments: browserArguments(safe),
      ),
    );
  } on Object {
    _opened.remove(safe)?.ignore();
    rethrow;
  }
}

Future<void> closeWebEnvironment() async {
  final opened = [..._opened.values];
  _opened.clear();
  for (final one in opened) {
    await (await one)?.dispose();
  }
}
