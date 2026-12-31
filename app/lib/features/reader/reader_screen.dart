import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/sources.dart';
import '../../src/rust/dto/stream.dart';
import 'chapter_loader.dart';
import 'page_image.dart';
import 'quiet_bars.dart';
import 'read_progress.dart';
import 'read_request.dart';
import 'reader_actions.dart';
import 'reader_controller.dart';
import 'reader_look.dart';
import 'reader_look_panel.dart';
import 'reader_notices.dart';
import 'reader_place.dart';
import 'reader_standby.dart';
import 'reader_turns.dart';
import 'reader_view.dart';
import 'reader_zoom.dart';
import 'stack_metrics.dart' show StackSpot;

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.request,
    this.loader,
    this.progress = const CoreReadProgress(),
    this.imageFor = networkPageImage,
    this.saveDelay = const Duration(seconds: 1),
    this.autoContinue = true,
    this.look = plainLook,
  });

  final bool autoContinue;
  final ReadRequest request;
  final ChapterLoader? loader;
  final ReadProgress progress;
  final PageImageFactory imageFor;
  final Duration saveDelay;
  final ReaderLook look;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final ReaderController _controller = ReaderController(
    request: widget.request,
    loader: widget.loader ?? ChapterLoader(),
    progress: widget.progress,
    saveDelay: widget.saveDelay,
    autoContinue: widget.autoContinue,
  );
  late final ReaderPlace _place = ReaderPlace(onSpot: _controller.onSpot)
    ..look = widget.look;
  final ReaderZoom _zoom = ReaderZoom();
  final QuietBars _bars = QuietBars();
  ChapterViewDto? _shown;
  int _known = 0;

  Size get _screen => MediaQuery.sizeOf(context);

  StackSpot get _reading =>
      (chapter: _controller.visible, page: _controller.page);

  double get _width => _zoom.pageWidthOf(_screen.width);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChange);
    _zoom.addListener(_onZoom);
    _controller.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wide = ScreenRoom.of(context).wide;
    _zoom.fit(
      readerPageWidth(_screen, wide: wide) / _screen.width,
      least: wide ? leastWideZoom : 1,
    );
    _place.resize(_width);
  }

  @override
  void didUpdateWidget(ReaderScreen old) {
    super.didUpdateWidget(old);
    _place.dress(widget.look, at: _reading);
  }

  void _onZoom() {
    _place.follow(_zoom, view: _screen.height);
  }

  void _onChange() {
    final chapters = _controller.chapters;
    if (chapters.isEmpty || !mounted) return;
    final first = chapters.first;
    if (identical(first, _shown)) {
      while (_known < chapters.length) {
        _place.append(chapters[_known++].pages.length);
      }
      return;
    }
    _shown = first;
    _known = 1;
    _place.open(first.pages.length, at: _controller.startPage);
    _bars.show();
    announceReaderStart(
      context,
      switchedFrom: first.switchedFrom,
      startPage: _controller.startPage,
    );
  }

  void _onAspect(int chapter, int page, double aspect) =>
      _place.learn((chapter: chapter, page: page), aspect, reading: _reading);

  bool _onScroll(ScrollNotification notice) {
    if (startsMoving(notice)) _bars.hide();
    _place.heard(notice);
    return false;
  }

  void _turn(int step) {
    if (_place.turn(step)) _bars.hide();
  }

  Future<void> _during(Future<void> Function() panel) async {
    _bars.hold(on: true);
    await panel();
    if (mounted) _bars.hold(on: false);
  }

  VoidCallback? _opening(UnitDto? target) =>
      target == null ? null : () => _controller.goTo(target);

  void _back() => Navigator.of(context).maybePop();

  @override
  void dispose() {
    _controller.removeListener(_onChange);
    _zoom.removeListener(_onZoom);
    _zoom.dispose();
    _controller.dispose();
    _place.dispose();
    _bars.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF000000),
    child: ReaderTurns(
      look: widget.look,
      onTurn: _turn,
      onGlide: _place.glide,
      onSize: (by) {
        if (!widget.look.paged) _zoom.step(by, _screen);
      },
      onMiddle: _bars.toggle,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, child) => _body(),
      ),
    ),
  );

  Widget _body() {
    if (_controller.error != null || _controller.view == null) {
      return readerStandby(
        title: readerTitle(widget.request, _controller.current),
        coverUrl: widget.request.coverUrl,
        onBack: _back,
        error: _controller.error,
        onRetry: _controller.load,
      );
    }
    return ReaderView(
      controller: _controller,
      place: _place,
      zoom: _zoom,
      bars: _bars,
      imageFor: widget.imageFor,
      onAspect: _onAspect,
      onScroll: _onScroll,
      onSide: (side) => _turn(widget.look.back ? -side : side),
      onBack: _back,
      onLook: () => _during(() => showReaderLook(context, _zoom)),
      onChapters: () => _during(() => showReaderChapters(context, _controller)),
      onPrevious: _opening(_controller.previous),
      onNext: _opening(_controller.next),
    );
  }
}
