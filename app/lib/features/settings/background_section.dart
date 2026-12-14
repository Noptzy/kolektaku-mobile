import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../platform/background_checks.dart';
import '../../platform/background_prefs.dart';
import '../collection/confirm_sheet.dart';
import 'settings_widgets.dart';
import 'offline_mode_switch.dart';

String backgroundHoursLabel(int hours) =>
    hours == backgroundOff ? 'Mati' : '$hours jam';

String backgroundSummary({required int hours, required bool cellular}) {
  if (hours == backgroundOff) return 'Mati';
  return 'Tiap $hours jam · ${cellular ? 'Wi-Fi dan data seluler' : 'Wi-Fi saja'}';
}

class BackgroundSection extends StatefulWidget {
  const BackgroundSection({super.key});

  @override
  State<BackgroundSection> createState() => _BackgroundSectionState();
}

class _BackgroundSectionState extends State<BackgroundSection> {
  int _hours = defaultBackgroundHours;
  bool _prepares = true;
  bool _cellular = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final hours = await BackgroundPrefs.hours();
    final prepares = await BackgroundPrefs.prepares();
    final cellular = await BackgroundPrefs.cellular();
    if (!mounted) return;
    setState(() {
      _hours = hours;
      _prepares = prepares;
      _cellular = cellular;
      _loaded = true;
    });
  }

  Future<void> _apply(Future<void> Function() change) async {
    await change();
    await scheduleBackground();
    await _load();
  }

  Future<void> _pickCellular(bool value) async {
    if (value) {
      final agreed = await confirmSheet(
        context,
        title: 'Pakai data seluler?',
        message:
            'Saat tidak ada Wi-Fi, Kolektaku akan memakai kuota untuk '
            'menyiapkan Beranda, detail, dan gambar di latar belakang.',
        confirmLabel: 'Izinkan',
      );
      if (agreed != true) return;
    }
    await _apply(() => BackgroundPrefs.setCellular(value));
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final theme = ShadTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OfflineModeSwitch(),
        ChoiceRow<int>(
          title: 'Periksa di latar setiap',
          hint: 'Android menggeser waktunya demi baterai.',
          options: [
            for (final hours in backgroundHourChoices)
              (hours, backgroundHoursLabel(hours)),
          ],
          value: _hours,
          onChanged: (hours) => _apply(() => BackgroundPrefs.setHours(hours)),
        ),
        SwitchRow(
          title: 'Siapkan data di latar',
          hint: 'Beranda, detail favorit, dan gambar sudah siap saat dibuka.',
          value: _prepares,
          onChanged: (value) =>
              _apply(() => BackgroundPrefs.setPrepares(value)),
        ),
        SwitchRow(
          title: 'Izinkan data seluler',
          hint: 'Bila mati, hanya berjalan saat terhubung Wi-Fi.',
          value: _cellular,
          onChanged: _pickCellular,
        ),
        Padding(
          padding: const EdgeInsets.all(Spacing.screenGutter),
          child: Text(
            'Tidak berjalan saat baterai lemah. Notifikasi episode dan '
            'chapter baru ikut diperiksa pada jadwal yang sama.',
            style: theme.textTheme.muted,
          ),
        ),
      ],
    );
  }
}
