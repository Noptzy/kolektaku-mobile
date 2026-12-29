import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_tokens.dart';
import 'setting_choice.dart';
import 'setting_row.dart';

class PlayerSettingsSheet extends StatefulWidget {
  const PlayerSettingsSheet({
    super.key,
    required this.choices,
    required this.changes,
    required this.close,
  });

  final List<SettingChoice> Function() choices;
  final Listenable changes;
  final VoidCallback close;

  @override
  State<PlayerSettingsSheet> createState() => _PlayerSettingsSheetState();
}

class _PlayerSettingsSheetState extends State<PlayerSettingsSheet> {
  String? _openId;

  void _back() => setState(() => _openId = null);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.changes,
    builder: (context, _) => _sheet(widget.choices()),
  );

  Widget _sheet(List<SettingChoice> choices) {
    final open = choices.where((choice) => choice.id == _openId).firstOrNull;
    return PopScope(
      canPop: open == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: ShadSheet(
        title: open == null
            ? const Text('Pengaturan pemutar')
            : _BackTitle(title: open.title, onBack: _back),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          child: open == null ? _hub(choices) : open.page(widget.close),
        ),
      ),
    );
  }

  Widget _hub(List<SettingChoice> choices) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final choice in choices)
          SettingRow(
            choice: choice,
            onTap: () => setState(() => _openId = choice.id),
          ),
      ],
    );
  }
}

class _BackTitle extends StatelessWidget {
  const _BackTitle({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: Spacing.sm,
      children: [
        ShadIconButton.ghost(
          key: const Key('player-settings-back'),
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: onBack,
        ),
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
