import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_icons.dart';
import '../../../data/providers/settings_providers.dart';
import 'menu/more_menu.dart';
import 'menu/player_menu.dart';
import 'player_button.dart';
import 'player_glass.dart';
import 'player_session.dart';
import 'player_settings.dart';

typedef MoreDeeds = List<Widget> Function(VoidCallback close);

List<SettingChoice> noChoices() => const [];

List<Widget> noDeeds(VoidCallback close) => const [];

class PlayerTools extends ConsumerWidget {
  const PlayerTools({
    super.key,
    required this.session,
    required this.onInteract,
    this.onMenu,
    this.audioPage,
    this.audioLabel,
    this.deeds = noDeeds,
    this.extra = noChoices,
  });

  final PlayerSession session;
  final VoidCallback onInteract;
  final ValueChanged<bool>? onMenu;
  final SettingPage? audioPage;
  final String? audioLabel;
  final MoreDeeds deeds;
  final List<SettingChoice> Function() extra;

  List<SettingChoice> _choices(WidgetRef ref) => settingChoices(
    session: session,
    onInteract: onInteract,
    audioPage: audioPage,
    audioLabel: audioLabel,
    look: ref.read(currentSettingsProvider),
  );

  Future<void> _open(BuildContext anchor, MenuBuilder menu) async {
    onMenu?.call(true);
    await showPlayerMenu(anchor, menu: menu);
    onMenu?.call(false);
    onInteract();
  }

  void _openTool(BuildContext anchor, WidgetRef ref, String id) => _open(
    anchor,
    (context, close) => ChoicePage(
      changes: settingChanges(session),
      close: close,
      find: () => _choices(ref).where((choice) => choice.id == id).firstOrNull,
    ),
  );

  void _openMore(BuildContext anchor) => _open(
    anchor,
    (context, close) => Consumer(
      builder: (context, ref, _) {
        ref.watch(currentSettingsProvider);
        return MoreMenu(
          changes: settingChanges(session),
          choices: () => [...extra(), ...moreChoices(_choices(ref))],
          deeds: deeds,
          close: close,
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) => PlayerGlass(
    radius: toolSize / 2,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ListenableBuilder(
        listenable: settingChanges(session),
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final choice in toolChoices(_choices(ref)))
              Builder(
                builder: (anchor) => PlayerButton(
                  key: Key('tool-${choice.id}'),
                  icon: choice.icon,
                  label: choice.label,
                  onTap: () => _openTool(anchor, ref, choice.id),
                ),
              ),
            Builder(
              builder: (anchor) => PlayerButton(
                key: const Key('tool-more'),
                icon: AppIcons.more,
                label: 'Lainnya',
                onTap: () => _openMore(anchor),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
