import 'package:flutter/widgets.dart';

typedef SettingPair = (Widget left, Widget right);

class SettingsBody {
  const SettingsBody({required this.groups, required this.pairs});

  final List<Widget> groups;
  final List<SettingPair> pairs;
}
