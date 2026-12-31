import 'package:flutter/widgets.dart';

import '../setting_id.dart';
import '../settings_pages.dart';
import '../stage/home_stage.dart';
import '../stage/news_stage.dart';
import '../stage/read_stage.dart';
import '../stage/watch_stage.dart';
import '../parts/setting_spot.dart';
import 'app_page.dart';
import 'news_page.dart';
import 'reading_page.dart';
import 'settings_body.dart';
import 'watching_page.dart';

SettingsBody settingsBodyOf(SettingsPage page) => switch (page) {
  SettingsPage.watching => watchingBody(),
  SettingsPage.reading => readingBody(),
  SettingsPage.app => appBody(),
  SettingsPage.news => newsBody(),
};

Widget settingsStageOf(SettingsPage page, {required bool roomy}) =>
    switch (page) {
      SettingsPage.watching => WatchStage(roomy: roomy),
      SettingsPage.reading => ReadStage(roomy: roomy),
      SettingsPage.app => HomeStage(roomy: roomy),
      SettingsPage.news => const NewsStage(),
    };

double wideStageHeight(SettingsPage page, double screen, {required bool two}) =>
    switch (page) {
      SettingsPage.watching when two => (screen - 522).clamp(280, 620),
      SettingsPage.reading when two => (screen - 378).clamp(280, 620),
      _ => (screen * 0.42).clamp(280, 460),
    };

SettingSignal? signalFor(SettingId? id, int turn) =>
    id == null ? null : (id: id, turn: turn);
