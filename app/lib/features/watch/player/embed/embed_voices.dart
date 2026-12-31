import 'dart:async';

import 'package:flutter/foundation.dart';

import '../playback_engine.dart';
import 'embed_remote.dart';

mixin EmbedVoices on EmbedRemote implements LiveVoices {
  @protected
  final ValueNotifier<List<HeardVoice>> heardVoices = ValueNotifier(const []);

  @protected
  SpokenLanguage get spoken;

  @override
  ValueListenable<List<HeardVoice>> get liveVoices => heardVoices;

  @protected
  Future<void> hearVoices(List<HeardVoice> heard) async {
    final link = pageLink;
    final wanted = await spoken.wanted(heard);
    if (link == null || !identical(link, pageLink)) return;
    _show(heard, wanted);
    final now = heard.where((one) => one.on).firstOrNull?.language;
    if (wanted != null && wanted != now) await link.voice(wanted);
  }

  @override
  void pickVoice(String language) {
    spoken.pick(language);
    _show(heardVoices.value, language);
    unawaited(pageLink?.voice(language));
  }

  void _show(List<HeardVoice> heard, String? wanted) => heardVoices.value = [
    for (final one in heard)
      (
        language: one.language,
        on: wanted == null ? one.on : one.language == wanted,
      ),
  ];
}
