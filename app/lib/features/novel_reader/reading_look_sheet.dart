import 'package:flutter/widgets.dart';

import '../settings/parts/setting_group.dart';
import '../settings/sheets/settings_sheet.dart';
import 'novel_rows.dart';

Future<void> showReadingLookSheet(BuildContext context) =>
    showSettingsSheet<void>(
      context: context,
      title: 'Tampilan baca',
      beside: true,
      builder: (context) =>
          SingleChildScrollView(child: SettingGroup(children: novelRows())),
    );
