import 'package:flutter/widgets.dart';

import 'menu/menu_item.dart';
import 'playback_engine.dart';
import 'subtitle_language_names.dart';

String spokenName(String language) =>
    subtitleLanguageNames[language] ?? language.toUpperCase();

String? voiceNow(LiveVoices? voices) {
  final on = voices?.liveVoices.value.where((one) => one.on).firstOrNull;
  return on == null ? null : spokenName(on.language);
}

class VoicePage extends StatelessWidget {
  const VoicePage({super.key, required this.voices, required this.onPicked});

  final LiveVoices voices;
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) {
    final heard = voices.liveVoices.value;
    return PlayerMenuOptions<String>(
      options: [
        for (final one in heard) (spokenName(one.language), one.language),
      ],
      selected: heard.where((one) => one.on).firstOrNull?.language ?? '',
      onPicked: (language) {
        voices.pickVoice(language);
        onPicked();
      },
    );
  }
}
