import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import '../../core/theme/app_icons.dart';
import 'setting_id.dart';

typedef SettingsPlace = ({SettingsPage page, SettingId? spot});

enum SettingsPage {
  watching('menonton', 'Menonton', AppIcons.play),
  reading('membaca', 'Membaca', AppIcons.book),
  app('aplikasi', 'Aplikasi', AppIcons.palette),
  news('notifikasi', 'Notifikasi', AppIcons.notifications);

  const SettingsPage(this.slug, this.title, this.icon);

  static const catalogKeys = (path: '${Routes.settings}/data-judul');

  final String slug;
  final String title;
  final IconData icon;

  String get path => '${Routes.settings}/$slug';

  static List<SettingsPage> get shown => [
    for (final page in values)
      if (page != news || defaultTargetPlatform == TargetPlatform.android) page,
  ];
}

const _oldPlaces = {
  'beranda': SettingId.homeFocus,
  'tampilan': SettingId.accent,
  'terjemahan': SettingId.translation,
  'sumber-video': SettingId.animeSources,
  'subtitle': SettingId.subtitleSize,
  'pemutar': SettingId.quality,
  'pembaca': SettingId.continuous,
  'unduhan': SettingId.saveQuality,
  'torrent': SettingId.torrent,
  'data-latar': SettingId.prepare,
  'kelola-sumber': SettingId.animeSources,
  'data-judul': SettingId.tmdbKey,
};

const _oldReleases = {'pembaruan', 'tentang'};

bool opensReleases(String slug) => _oldReleases.contains(slug);

String settingPath(SettingId id) => '${id.page.path}?setelan=${id.name}';

SettingsPlace settingsPlaceOf(String slug, {String? spot}) {
  final old = _oldPlaces[slug];
  final id = SettingId.values.asNameMap()[spot] ?? old;
  final page =
      id?.page ??
      SettingsPage.values.firstWhere(
        (one) => one.slug == slug,
        orElse: () => SettingsPage.watching,
      );
  return SettingsPage.shown.contains(page)
      ? (page: page, spot: id)
      : (page: SettingsPage.watching, spot: null);
}
