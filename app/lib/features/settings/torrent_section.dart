import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/torrent.dart';

final torrentSettingsProvider = FutureProvider<TorrentSettingsDto>(
  (ref) => ref.watch(torrentGatewayProvider).settings(),
);
