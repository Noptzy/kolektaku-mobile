import 'package:flutter/widgets.dart';

import '../../platform/device_kind.dart';
import '../../src/rust/dto/torrent.dart';
import '../collection/confirm_sheet.dart';
import 'torrent_offer.dart';

Future<bool> confirmTorrentData(BuildContext context, TorrentChoiceDto choice) {
  return confirmSheet(
    context,
    title: 'Putar torrent lewat data seluler?',
    message:
        'Episode ini sekitar ${megabytes(choice.episodeBytes)} dan akan memakai '
        'kuota. ${onWindows ? 'Komputer' : 'HP'} tidak ikut mengunggah.',
    confirmLabel: 'Putar',
  );
}
