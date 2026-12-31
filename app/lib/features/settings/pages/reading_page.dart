import '../parts/pref_rows.dart';
import '../parts/setting_group.dart';
import '../setting_id.dart';
import '../settings_edit.dart';
import '../settings_labels.dart';
import 'comic_rows.dart';
import 'settings_body.dart';

SettingsBody readingBody() {
  final comic = SettingGroup(
    name: 'Komik',
    children: [
      const ComicViewRow(),
      comicDirectionRow(),
      PrefToggle(
        id: SettingId.continuous,
        hint: 'Berlaku juga di novel.',
        read: (now) => now.continuousReading,
        write: (now, value) => now.copyWith(continuousReading: value),
      ),
    ],
  );
  final novel = SettingGroup(
    name: 'Novel',
    children: [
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
    ],
  );
  return SettingsBody(groups: [comic, novel], pairs: [(comic, novel)]);
}
