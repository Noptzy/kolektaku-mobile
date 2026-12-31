import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gateways/art_gateway.dart';
import '../gateways/bridge_catalog_gateway.dart';
import '../gateways/bridge_library_gateway.dart';
import '../gateways/catalog_gateway.dart';
import '../gateways/catalog_key_gateway.dart';
import '../gateways/film_gateway.dart';
import '../gateways/highlight_gateway.dart';
import '../gateways/library_gateway.dart';
import '../gateways/network_gateway.dart';
import '../gateways/offline_gateway.dart';
import '../gateways/scene_gateway.dart';
import '../gateways/schedule_gateway.dart';
import '../gateways/settings_gateway.dart';
import '../gateways/source_gateway.dart';
import '../gateways/torrent_gateway.dart';
import '../gateways/translation_gateway.dart';

final catalogGatewayProvider = Provider<CatalogGateway>(
  (ref) => const BridgeCatalogGateway(),
);

final artGatewayProvider = Provider<ArtGateway>(
  (ref) => const BridgeArtGateway(),
);

final catalogKeyGatewayProvider = Provider<CatalogKeyGateway>(
  (ref) => const BridgeCatalogKeyGateway(),
);

final filmGatewayProvider = Provider<FilmGateway>(
  (ref) => const BridgeFilmGateway(),
);

final libraryGatewayProvider = Provider<LibraryGateway>(
  (ref) => const BridgeLibraryGateway(),
);

final sourceGatewayProvider = Provider<SourceGateway>(
  (ref) => const BridgeSourceGateway(),
);

final networkGatewayProvider = Provider<NetworkGateway>(
  (ref) => const BridgeNetworkGateway(),
);

final torrentGatewayProvider = Provider<TorrentGateway>(
  (ref) => const BridgeTorrentGateway(),
);

final offlineGatewayProvider = Provider<OfflineGateway>(
  (ref) => const BridgeOfflineGateway(),
);

final sceneGatewayProvider = Provider<SceneGateway>(
  (ref) => const BridgeSceneGateway(),
);

final scheduleGatewayProvider = Provider<ScheduleGateway>(
  (ref) => const BridgeScheduleGateway(),
);

final settingsGatewayProvider = Provider<SettingsGateway>(
  (ref) => const BridgeSettingsGateway(),
);

final translationGatewayProvider = Provider<TranslationGateway>(
  (ref) => const BridgeTranslationGateway(),
);

final highlightGatewayProvider = Provider<HighlightGateway>(
  (ref) => const BridgeHighlightGateway(),
);
