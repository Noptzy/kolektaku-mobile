import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import 'hub/hub_phone.dart';
import 'pages/settings_wide.dart';
import 'settings_pages.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenRoom.of(context).wide
      ? const SettingsWide(page: SettingsPage.watching)
      : const HubPhone();
}
