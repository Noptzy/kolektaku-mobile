import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/screen_room.dart';
import '../../data/providers/settings_providers.dart';
import '../settings/pages/comic_rows.dart';
import '../settings/parts/setting_group.dart';
import '../settings/sheets/settings_sheet.dart';
import 'reader_look.dart';
import 'reader_size_row.dart';
import 'reader_zoom.dart';

Future<void> showReaderLook(BuildContext context, ReaderZoom zoom) =>
    showSettingsSheet<void>(
      context: context,
      title: 'Tampilan baca',
      beside: true,
      builder: (context) => _LookRows(zoom: zoom),
    );

class _LookRows extends ConsumerWidget {
  const _LookRows({required this.zoom});

  final ReaderZoom zoom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = ScreenRoom.of(context).wide;
    final look = readerLookOf(ref.watch(currentSettingsProvider), wide: wide);
    return SingleChildScrollView(
      child: SettingGroup(
        children: [
          const ComicViewRow(),
          comicDirectionRow(),
          if (wide) ReaderSizeRow(zoom: zoom, asleep: look.paged),
        ],
      ),
    );
  }
}
