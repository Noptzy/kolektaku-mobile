import 'package:flutter/widgets.dart';

import '../setting_choice.dart';
import 'menu_frame.dart';
import 'menu_item.dart';

class ChoicePage extends StatelessWidget {
  const ChoicePage({
    super.key,
    required this.changes,
    required this.find,
    required this.close,
  });

  final Listenable changes;
  final SettingChoice? Function() find;
  final VoidCallback close;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: changes,
    builder: (context, _) {
      final choice = find();
      if (choice == null) return const _Gone();
      return PlayerMenuFrame(title: choice.title, child: choice.page(close));
    },
  );
}

class _Gone extends StatefulWidget {
  const _Gone();

  @override
  State<_Gone> createState() => _GoneState();
}

class _GoneState extends State<_Gone> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class MoreMenu extends StatefulWidget {
  const MoreMenu({
    super.key,
    required this.changes,
    required this.choices,
    required this.deeds,
    required this.close,
  });

  final Listenable changes;
  final List<SettingChoice> Function() choices;
  final List<Widget> Function(VoidCallback close) deeds;
  final VoidCallback close;

  @override
  State<MoreMenu> createState() => _MoreMenuState();
}

class _MoreMenuState extends State<MoreMenu> {
  String? _openId;

  void _back() => setState(() => _openId = null);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.changes,
    builder: (context, _) => _menu(widget.choices()),
  );

  Widget _menu(List<SettingChoice> choices) {
    final open = choices.where((choice) => choice.id == _openId).firstOrNull;
    return PopScope(
      canPop: open == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: PlayerMenuFrame(
        title: open?.title ?? 'Lainnya',
        onBack: open == null ? null : _back,
        child: open == null ? _list(choices) : open.page(_leave),
      ),
    );
  }

  void _leave() {
    _back();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.close());
  }

  Widget _list(List<SettingChoice> choices) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final choice in choices)
        PlayerMenuItem(
          key: Key('settings-row-${choice.id}'),
          icon: choice.icon,
          label: choice.label,
          value: choice.value,
          opens: true,
          onTap: () => setState(() => _openId = choice.id),
        ),
      ...widget.deeds(widget.close),
    ],
  );
}
