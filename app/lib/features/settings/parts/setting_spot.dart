import 'package:flutter/widgets.dart';

import '../setting_id.dart';

typedef SettingSignal = ({SettingId id, int turn});

class SettingSpot extends InheritedWidget {
  const SettingSpot({super.key, required this.signal, required super.child});

  final SettingSignal? signal;

  static SettingSignal? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingSpot>()?.signal;

  @override
  bool updateShouldNotify(SettingSpot old) => signal != old.signal;
}
