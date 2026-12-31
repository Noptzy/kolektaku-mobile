import 'package:flutter/widgets.dart';

import '../settings/parts/pref_rows.dart';
import '../settings/setting_id.dart';
import '../settings/settings_edit.dart';
import '../settings/settings_labels.dart';

List<Widget> novelRows() => [
  PrefChoice(
    id: SettingId.readingSize,
    options: readingSizeOptions,
    stepped: true,
    read: (now) => now.readingSize,
    write: (now, value) => now.copyWith(readingSize: value),
  ),
  PrefChoice(
    id: SettingId.readingSpacing,
    options: readingSpacingOptions,
    read: (now) => now.readingSpacing,
    write: (now, value) => now.copyWith(readingSpacing: value),
  ),
  PrefChoice(
    id: SettingId.readingFace,
    options: readingFaceOptions,
    read: (now) => now.readingFace,
    write: (now, value) => now.copyWith(readingFace: value),
  ),
  PrefChoice(
    id: SettingId.readingPaper,
    options: readingPaperOptions,
    read: (now) => now.readingPaper,
    write: (now, value) => now.copyWith(readingPaper: value),
  ),
];
