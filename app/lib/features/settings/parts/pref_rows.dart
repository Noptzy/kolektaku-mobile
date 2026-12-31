import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/settings_providers.dart';
import '../../../src/rust/dto/settings.dart';
import '../setting_id.dart';
import '../settings_labels.dart';
import '../swatch_row.dart' show Swatch;
import 'setting_choice.dart';
import 'setting_frame.dart';
import 'setting_swatches.dart';
import 'setting_switch.dart';

typedef PrefRead<T> = T Function(SettingsDto now);
typedef PrefWrite<T> = SettingsDto Function(SettingsDto now, T value);

void _save<T>(WidgetRef ref, PrefWrite<T> write, T value) =>
    ref.read(settingsProvider.notifier).change((now) => write(now, value));

class PrefChoice<T> extends ConsumerWidget {
  const PrefChoice({
    super.key,
    required this.id,
    required this.options,
    required this.read,
    required this.write,
    this.asleep,
    this.stepped = false,
    this.onSaved,
  });

  final SettingId id;
  final Options<T> options;
  final PrefRead<T> read;
  final PrefWrite<T> write;
  final PrefRead<bool>? asleep;
  final bool stepped;
  final VoidCallback? onSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(currentSettingsProvider);
    return SettingChoice<T>(
      id: id,
      options: options,
      value: read(now),
      asleep: asleep?.call(now) ?? false,
      stepped: stepped,
      onChanged: (value) {
        _save(ref, write, value);
        onSaved?.call();
      },
    );
  }
}

class PrefToggle extends ConsumerWidget {
  const PrefToggle({
    super.key,
    required this.id,
    required this.read,
    required this.write,
    this.hint,
  });

  final SettingId id;
  final PrefRead<bool> read;
  final PrefWrite<bool> write;
  final String? hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingToggle(
    id: id,
    hint: hint,
    value: read(ref.watch(currentSettingsProvider)),
    onChanged: (value) => _save(ref, write, value),
  );
}

class PrefSwatches<T> extends ConsumerWidget {
  const PrefSwatches({
    super.key,
    required this.id,
    required this.options,
    required this.read,
    required this.write,
    this.asleep,
  });

  final SettingId id;
  final List<Swatch<T>> options;
  final PrefRead<T> read;
  final PrefWrite<T> write;
  final PrefRead<bool>? asleep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(currentSettingsProvider);
    return SettingFrame(
      key: Key('setting-${id.name}'),
      id: id,
      title: id.title,
      wraps: true,
      asleep: asleep?.call(now) ?? false,
      control: SettingSwatches<T>(
        options: options,
        value: read(now),
        onChanged: (value) => _save(ref, write, value),
      ),
    );
  }
}
