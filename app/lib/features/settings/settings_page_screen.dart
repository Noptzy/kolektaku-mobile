import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import 'pages/settings_phone.dart';
import 'pages/settings_wide.dart';
import 'settings_pages.dart';
import 'sheets/release_sheet.dart';

class SettingsPageScreen extends StatefulWidget {
  const SettingsPageScreen({super.key, required this.slug, this.spot});

  final String slug;
  final String? spot;

  @override
  State<SettingsPageScreen> createState() => _SettingsPageScreenState();
}

class _SettingsPageScreenState extends State<SettingsPageScreen> {
  @override
  void initState() {
    super.initState();
    if (!opensReleases(widget.slug)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showReleaseSheet(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final (:page, :spot) = opensReleases(widget.slug)
        ? (page: SettingsPage.app, spot: null)
        : settingsPlaceOf(widget.slug, spot: widget.spot);
    return ScreenRoom.of(context).wide
        ? SettingsWide(page: page, spot: spot)
        : SettingsPhone(page: page, spot: spot);
  }
}
