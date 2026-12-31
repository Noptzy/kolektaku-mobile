import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../data/providers/connectivity_providers.dart';
import '../../../platform/background_prefs.dart';
import '../news_prefs.dart';
import '../news_test_signal.dart';
import '../parts/setting_group.dart';
import '../parts/setting_links.dart';
import '../parts/setting_switch.dart';
import '../setting_id.dart';
import '../sheets/pick_sheet.dart';
import '../sheets/ask_sheet.dart';
import 'settings_body.dart';
import 'source_rows.dart' show offlineHint;

const _denied = 'Izin notifikasi ditolak. Aktifkan lewat pengaturan HP.';

void _say(BuildContext context, String message) {
  if (!context.mounted) return;
  ShadToaster.of(context).show(ShadToast(description: Text(message)));
}

SettingsBody newsBody() {
  const checks = SettingGroup(
    children: [
      _HoursRow(),
      _NewsToggle(id: SettingId.notify),
      _NewsToggle(id: SettingId.prepare),
      _NewsToggle(id: SettingId.cellular),
    ],
  );
  const help = SettingGroup(
    name: 'Tidak dapat kabar?',
    children: [_TestRow(), _CheckRow()],
  );
  return const SettingsBody(groups: [checks, help], pairs: [(checks, help)]);
}

class _HoursRow extends ConsumerWidget {
  const _HoursRow();

  Future<void> _pick(BuildContext context, WidgetRef ref, int now) async {
    final picked = await pickFromSheet<int>(
      context,
      title: SettingId.hours.title,
      options: [
        for (final hours in backgroundHourChoices) (hours, hoursLabel(hours)),
      ],
      value: now,
    );
    if (picked != null) {
      await ref.read(newsPrefsProvider.notifier).setHours(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(newsPrefsProvider).value ?? const NewsPrefs();
    final offline = ref.watch(offlineModeProvider);
    return SettingLink(
      id: SettingId.hours,
      value: hoursLabel(now.hours),
      hint: offline ? offlineHint : null,
      asleep: offline,
      onTap: () => _pick(context, ref, now.hours),
    );
  }
}

class _NewsToggle extends ConsumerWidget {
  const _NewsToggle({required this.id});

  final SettingId id;

  Future<void> _change(BuildContext context, WidgetRef ref, bool on) async {
    final prefs = ref.read(newsPrefsProvider.notifier);
    if (id == SettingId.prepare) return prefs.setPrepares(on);
    if (id == SettingId.notify) {
      final heard = await prefs.setNotify(on);
      if (!heard && context.mounted) _say(context, _denied);
      return;
    }
    if (on) {
      final agreed = await askFirst(
        context,
        title: 'Pakai data seluler?',
        message:
            'Saat tidak ada Wi-Fi, Kolektaku memakai kuota untuk menyiapkan '
            'Beranda, detail, dan gambar.',
        agree: 'Izinkan',
      );
      if (!agreed) return;
    }
    await prefs.setCellular(on);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(newsPrefsProvider).value ?? const NewsPrefs();
    final idle = now.idle || ref.watch(offlineModeProvider);
    final chosen = switch (id) {
      SettingId.notify => now.notify,
      SettingId.prepare => now.prepares,
      _ => now.cellular,
    };
    return SettingToggle(
      id: id,
      value: chosen && !idle,
      asleep: idle,
      onChanged: (on) => _change(context, ref, on),
    );
  }
}

class _TestRow extends ConsumerWidget {
  const _TestRow();

  Future<void> _send(BuildContext context, WidgetRef ref) async {
    ref.read(newsTestSignalProvider.notifier).ring();
    final device = ref.read(deviceNotifierProvider);
    try {
      if (!await ref.read(newsPrefsProvider.notifier).allowed()) {
        if (context.mounted) _say(context, _denied);
        return;
      }
      await device.showTest();
    } on Object {
      if (context.mounted) {
        _say(context, 'Belum bisa ditampilkan. Periksa pengaturan HP.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingAction(
    id: SettingId.notifyTest,
    label: 'Kirim',
    hint: 'Tidak muncul? Izinkan Kolektaku di pengaturan baterai HP.',
    onTap: () => _send(context, ref),
  );
}

class _CheckRow extends ConsumerStatefulWidget {
  const _CheckRow();

  @override
  ConsumerState<_CheckRow> createState() => _CheckRowState();
}

class _CheckRowState extends ConsumerState<_CheckRow> {
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    var message = 'Belum ada episode atau chapter baru.';
    try {
      if (await ref.read(newsPrefsProvider.notifier).allowed()) {
        final events = await ref.read(followCheckProvider)();
        if (events.isNotEmpty) {
          await ref.read(deviceNotifierProvider).showEvents(events);
          message = '${events.length} kabar baru dikirim.';
        }
      } else {
        message = _denied;
      }
    } on Object {
      message = 'Belum bisa memeriksa. Coba lagi sebentar lagi.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _say(context, message);
  }

  @override
  Widget build(BuildContext context) => SettingAction(
    id: SettingId.notifyCheck,
    label: _busy ? 'Mengecek…' : 'Cek',
    asleep: ref.watch(offlineModeProvider),
    onTap: _busy ? null : _check,
  );
}
