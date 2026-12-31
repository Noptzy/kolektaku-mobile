import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../data/providers/gateway_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/novel.dart';
import '../reader/quiet_bars.dart';
import '../reader/reader_chapters.dart';
import '../reader/reader_look.dart';
import '../reader/reader_turns.dart';
import '../watch/episodes_sheet.dart';
import 'block_scroll.dart';
import 'highlight_actions.dart';
import 'highlight_book.dart';
import 'novel_blocks.dart';
import 'novel_controller.dart';
import 'novel_failure.dart';
import 'novel_loader.dart';
import 'novel_moves.dart';
import 'novel_notices.dart';
import 'novel_progress.dart';
import 'novel_reading.dart';
import 'novel_request.dart';
import 'reading_look.dart';
import 'reading_look_sheet.dart';

class NovelScreen extends ConsumerStatefulWidget {
  const NovelScreen({
    super.key,
    required this.request,
    this.loader,
    this.progress = const CoreNovelProgress(),
    this.imageFor = networkIllustration,
    this.saveDelay = const Duration(seconds: 1),
    this.autoContinue = true,
  });

  final bool autoContinue;
  final NovelRequest request;
  final NovelLoader? loader;
  final NovelProgress progress;
  final NovelImageFactory imageFor;
  final Duration saveDelay;

  @override
  ConsumerState<NovelScreen> createState() => _NovelScreenState();
}

class _NovelScreenState extends ConsumerState<NovelScreen> {
  late final NovelController _controller = NovelController(
    request: widget.request,
    loader: widget.loader ?? NovelLoader(),
    progress: widget.progress,
    saveDelay: widget.saveDelay,
    autoContinue: widget.autoContinue,
  );
  late final HighlightBook _book = HighlightBook(
    gateway: ref.read(highlightGatewayProvider),
    reference: widget.request.reference,
  );
  late final HighlightActions _highlights = HighlightActions(
    book: _book,
    controller: _controller,
    request: widget.request,
  );
  final GlobalKey _listKey = GlobalKey();
  ScrollController _scroll = ScrollController();
  NovelChapterDto? _shown;
  final QuietBars _bars = QuietBars();
  bool _probing = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChange);
    _controller.load();
  }

  void _onChange() {
    _highlights.loadAll();
    final view = _controller.chapters.firstOrNull;
    if (view == null || identical(view, _shown) || !mounted) return;
    _shown = view;
    _scroll.dispose();
    _scroll = ScrollController();
    _bars.show();
    final start = _controller.startBlock;
    if (start > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        jumpToBlock(_scroll, () => _listKey.currentContext, start);
      });
    }
    announceChapter(context, view);
  }

  bool _onScroll(ScrollNotification notification) {
    barsFollow(_bars, notification);
    if (notification is ScrollUpdateNotification ||
        notification is ScrollEndNotification) {
      _probeAfterLayout();
    }
    return false;
  }

  void _probeAfterLayout() {
    if (_probing) return;
    _probing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _probing = false;
      if (!mounted) return;
      final index = firstVisibleBlock(_listKey.currentContext);
      if (index != null) _controller.onFlat(index);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _during(Future<void> Function() panel) async {
    _bars.hold(on: true);
    await panel();
    if (mounted) _bars.hold(on: false);
  }

  Future<void> _chapters() => showChapterPanel(
    context,
    units: _controller.units,
    current: _controller.current,
    kind: MediaKindDto.novel,
    onPick: _controller.goTo,
  );

  void _seek(int block) => jumpToBlock(
    _scroll,
    () => _listKey.currentContext,
    _controller.flatOf(block),
  );

  String _title() =>
      '${widget.request.title}  ·  ${episodeTag(MediaKindDto.novel, _controller.current)}';

  void _back() => Navigator.of(context).maybePop();

  @override
  void dispose() {
    _controller.removeListener(_onChange);
    _controller.dispose();
    _book.dispose();
    _scroll.dispose();
    _bars.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = novelLookOf(ref.watch(currentSettingsProvider));
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, _book]),
      builder: (context, child) => ColoredBox(
        color: _controller.view == null
            ? ShadTheme.of(context).colorScheme.background
            : look.tone.page,
        child: _body(look),
      ),
    );
  }

  Widget _body(NovelLook look) {
    if (_controller.error != null || _controller.view == null) {
      return novelStandby(
        _controller,
        title: _title(),
        coverUrl: widget.request.coverUrl,
        onBack: _back,
      );
    }
    return ReaderTurns(
      look: plainLook,
      onTurn: (_) {},
      onGlide: (share) => glideBy(_scroll, share),
      onSize: (_) {},
      onMiddle: _bars.toggle,
      child: NovelReading(
        controller: _controller,
        highlights: _highlights,
        scroll: _scroll,
        listKey: _listKey,
        bars: _bars,
        look: look,
        imageFor: widget.imageFor,
        onScroll: _onScroll,
        onSeek: _seek,
        onBack: _back,
        onLook: () => _during(() => showReadingLookSheet(context)),
        onChapters: () => _during(_chapters),
        onGo: _controller.goTo,
      ),
    );
  }
}
