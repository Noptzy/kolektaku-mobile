import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../src/rust/dto/settings.dart';
import '../../settings/settings_labels.dart';
import 'player_menus.dart';
import 'player_session.dart';
import 'setting_choice.dart';
import 'subtitle_logic.dart';
import 'subtitle_look_page.dart';
import 'subtitle_shift_page.dart';
import 'translation_logic.dart';

const _lateNote = 'masih dimuat';

List<SettingChoice> subtitleChoices(
  PlayerSession session,
  SettingsDto look,
  VoidCallback onInteract,
) {
  final extras = session.extras;
  if (!extras.hasSubtitles) return const [];
  return [
    (
      id: 'subtitle',
      icon: AppIcons.subtitle,
      label: 'Subtitle',
      title: 'Subtitle',
      value: _subtitleValue(session),
      page: (close) => _subtitlePage(session, onInteract, close),
    ),
    if (extras.subtitle.value != null) ...[
      (
        id: 'subtitle-look',
        icon: LucideIcons.type,
        label: 'Tampilan subtitle',
        title: 'Tampilan subtitle',
        value: sizeOptions
            .firstWhere((option) => option.$1 == look.subtitleSize)
            .$2,
        page: (_) => const SubtitleLookPage(),
      ),
      (
        id: 'subtitle-shift',
        icon: LucideIcons.timer,
        label: 'Waktu subtitle',
        title: 'Waktu subtitle',
        value: shiftLabel(extras.subtitleShift.value),
        page: (_) => SubtitleShiftPage(shift: extras.subtitleShift),
      ),
    ],
  ];
}

String? _translationLabel(PlayerSession session) {
  final cues = session.extras.subtitleCues;
  final target = session.settings.translation;
  return switch (cues.status.value) {
    TranslationStatus.translated => translatedTitle(target),
    TranslationStatus.working => translatingTitle(target),
    _ => null,
  };
}

String _subtitleValue(PlayerSession session) {
  final current = session.extras.subtitle.value;
  if (current == null) return 'Mati';
  final title = _translationLabel(session) ?? subtitleTitle(current);
  return _isLate(session) ? '$title · $_lateNote' : title;
}

bool _isLate(PlayerSession session) {
  final cues = session.extras.subtitleCues;
  return cues.waiting.value || cues.slow.value;
}

String? _currentLabel(PlayerSession session) {
  final current = session.extras.subtitle.value;
  if (current == null || !_isLate(session)) return _translationLabel(session);
  return '${subtitleTitle(current)} · $_lateNote';
}

Widget? _translationButton(
  PlayerSession session,
  VoidCallback onInteract,
  VoidCallback close,
) {
  final cues = session.extras.subtitleCues;
  void after(VoidCallback action) {
    action();
    onInteract();
    close();
  }

  if (cues.canToggleOriginal) {
    return originalTextToggle(
      showingOriginal: cues.showingOriginal.value,
      onPressed: () => after(cues.toggleOriginal),
    );
  }
  if (!cues.canTranslate) return null;
  return translateNowButton(
    target: session.settings.translation,
    onPressed: () => after(() => cues.translateNow()),
  );
}

Widget _subtitlePage(
  PlayerSession session,
  VoidCallback onInteract,
  VoidCallback close,
) {
  return subtitleOptions(
    tracks: session.extras.available,
    current: session.extras.subtitle.value,
    currentLabel: _currentLabel(session),
    originalToggle: _translationButton(session, onInteract, close),
    onPicked: (track) {
      session.extras.pickSubtitle(track);
      onInteract();
      close();
    },
  );
}
