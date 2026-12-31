import 'package:flutter/widgets.dart';

import '../setting_id.dart';
import '../settings_labels.dart';
import 'setting_frame.dart';
import 'setting_segments.dart';

class SettingChoice<T> extends StatelessWidget {
  const SettingChoice({
    super.key,
    required this.id,
    required this.options,
    required this.value,
    required this.onChanged,
    this.asleep = false,
    this.stepped = false,
  });

  final SettingId id;
  final Options<T> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool asleep;
  final bool stepped;

  @override
  Widget build(BuildContext context) => SettingFrame(
    key: Key('setting-${id.name}'),
    id: id,
    title: id.title,
    asleep: asleep,
    wraps: true,
    control: SettingSegments<T>(
      options: options,
      value: value,
      onChanged: onChanged,
      stepped: stepped,
    ),
  );
}
