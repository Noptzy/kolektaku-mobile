import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import 'episode_info_map.dart';
import 'episode_row.dart';
import 'episode_window.dart';
import 'episode_windows.dart';

class EpisodeSection extends StatefulWidget {
  const EpisodeSection({
    super.key,
    required this.units,
    required this.kind,
    required this.progress,
    required this.descending,
    required this.onToggleOrder,
    required this.onOpen,
    this.focus,
    this.infos = const {},
    this.nowPlaying,
    this.playingKey,
    this.art,
  });

  final List<UnitDto> units;
  final MediaKindDto kind;
  final Map<double, ProgressDto> progress;
  final bool descending;
  final VoidCallback onToggleOrder;
  final ValueChanged<UnitDto> onOpen;
  final double? focus;
  final EpisodeInfos infos;
  final double? nowPlaying;
  final Key? playingKey;
  final String? art;

  @override
  State<EpisodeSection> createState() => _EpisodeSectionState();
}

class _EpisodeSectionState extends State<EpisodeSection> {
  final TextEditingController _jump = TextEditingController();
  int _window = 0;
  double? _highlight;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    final focus = widget.focus;
    if (focus != null) {
      _window = windowIndexOf(_sorted, focus);
      _highlight = focus;
    }
  }

  @override
  void didUpdateWidget(EpisodeSection old) {
    super.didUpdateWidget(old);
    final playing = widget.nowPlaying;
    if (playing == null || playing == old.nowPlaying) return;
    _window = windowIndexOf(_sorted, playing);
    _highlight = null;
  }

  @override
  void dispose() {
    _jump.dispose();
    super.dispose();
  }

  List<UnitDto> get _sorted =>
      sortedUnits(widget.units, descending: widget.descending);

  void _toJump() {
    final wanted = double.tryParse(_jump.text.trim().replaceAll(',', '.'));
    final sorted = _sorted;
    final at = wanted == null ? null : indexOfNumber(sorted, wanted);
    setState(() {
      _missing = at == null;
      if (at != null) {
        _window = at ~/ windowSize;
        _highlight = wanted;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _sorted;
    final windows = windowsFor(sorted.length);
    final index = _window.clamp(0, windows.isEmpty ? 0 : windows.length - 1);
    final slice = windows.isEmpty
        ? sorted
        : sorted.sublist(windows[index].start, windows[index].end);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _controls(sorted, windows, index)),
        SliverList.builder(
          itemCount: slice.length,
          itemBuilder: (context, position) {
            final unit = slice[position];
            final playing = unit.number == widget.nowPlaying;
            return EpisodeRow(
              key: playing ? widget.playingKey : null,
              nowPlaying: playing,
              art: widget.art,
              unit: unit,
              kind: widget.kind,
              info: widget.infos[unit.number],
              progress: widget.progress[unit.number],
              highlighted: unit.number == _highlight,
              onTap: () => widget.onOpen(unit),
            );
          },
        ),
      ],
    );
  }

  Widget _controls(List<UnitDto> sorted, List<UnitWindow> windows, int index) {
    final theme = ShadTheme.of(context);
    final anime = widget.kind == MediaKindDto.anime;
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.md, bottom: Spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.md,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.screenGutter,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${sorted.length} ${anime ? 'episode' : 'chapter'}',
                    style: theme.textTheme.muted,
                  ),
                ),
                ShadButton.ghost(
                  onPressed: widget.onToggleOrder,
                  size: ShadButtonSize.sm,
                  leading: const Icon(LucideIcons.arrowUpDown, size: 16),
                  child: Text(
                    widget.descending ? 'Terbaru dulu' : 'Terlama dulu',
                  ),
                ),
              ],
            ),
          ),
          if (windows.isNotEmpty)
            EpisodeWindows(
              labels: [for (final window in windows) window.label(sorted)],
              selected: index,
              kind: widget.kind,
              jump: _jump,
              missing: _missing,
              onPick: (picked) => setState(() {
                _window = picked;
                _highlight = null;
              }),
              onJump: _toJump,
            ),
        ],
      ),
    );
  }
}
