import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/library.dart';
import '../search/search_bar_icon.dart';
import 'collection_sections.dart';
import 'history_grid.dart';
import 'history_logic.dart';

const _searchWidth = 480.0;

class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.items,
    required this.needsNetwork,
    required this.onOpen,
    required this.onRemove,
    required this.onClear,
    required this.onClose,
  });

  final List<ProgressDto> items;
  final bool Function(ProgressDto item) needsNetwork;
  final ValueChanged<ProgressDto> onOpen;
  final ValueChanged<ProgressDto> onRemove;
  final VoidCallback? onClear;
  final VoidCallback onClose;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _query = TextEditingController();
  final Set<String> _removed = {};

  @override
  void didUpdateWidget(HistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.items, widget.items)) _removed.clear();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _remove(ProgressDto item) {
    setState(() => _removed.add(historyKey(item)));
    widget.onRemove(item);
  }

  List<Widget> _tools() => [
    if (widget.onClear != null && widget.items.isNotEmpty)
      ShadButton.link(
        key: const Key('clear-history'),
        onPressed: widget.onClear,
        size: ShadButtonSize.sm,
        child: const Text('Hapus semua'),
      ),
    SearchBarIcon(
      key: const Key('close-history'),
      icon: AppIcons.close,
      label: 'Tutup riwayat',
      onTap: widget.onClose,
    ),
  ];

  Widget _search() => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _searchWidth),
      child: ShadInput(
        key: const Key('history-search'),
        controller: _query,
        placeholder: const Text('Cari riwayat…'),
        leading: const Icon(AppIcons.search, size: 20),
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final left = [
      for (final item in widget.items)
        if (!_removed.contains(historyKey(item))) item,
    ];
    final shown = filterHistory(left, _query.text);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: SizedBox(height: room.sectionGap)),
        SliverToBoxAdapter(
          child: SectionTitle(text: 'Riwayat', tools: _tools()),
        ),
        if (left.isNotEmpty)
          SliverPadding(
            padding: room.sides + const EdgeInsets.only(bottom: Spacing.md),
            sliver: SliverToBoxAdapter(child: _search()),
          ),
        if (shown.isEmpty)
          SliverToBoxAdapter(
            child: EmptyNote(
              text: left.isEmpty
                  ? 'Belum ada riwayat di sini.'
                  : historyNoMatch(_query.text.trim()),
            ),
          )
        else
          HistoryGrid(
            items: shown,
            needsNetwork: widget.needsNetwork,
            onOpen: widget.onOpen,
            onRemove: _remove,
          ),
      ],
    );
  }
}
