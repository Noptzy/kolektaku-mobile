import 'package:flutter/widgets.dart';

typedef SettingPage = Widget Function(VoidCallback close);

typedef SettingChoice = ({
  String id,
  IconData icon,
  String label,
  String title,
  String value,
  SettingPage page,
});
