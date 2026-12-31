part of 'watch_screen.dart';

class _WatchScreenState extends State<WatchScreen> {
  late final WatchHold _hold = WatchHold.of(
    context,
    pip: widget.pip,
    awake: widget.awake,
  );
  late final bool _returned = _hold.begin(widget.request, _fresh);
  WatchController get _controller => _hold.controller;

  WatchController _fresh(PipHost pip) => WatchController(
    request: widget.request,
    loader: widget.loader ?? EpisodeLoader(),
    engineFactory: widget.engineFactory,
    progress: widget.progress,
    pip: pip,
    autoNextDelay: widget.autoNextDelay,
    settings: widget.settings,
    cueLoader: widget.cueLoader,
  );

  late final ControlsVisibility _controls = ControlsVisibility(
    isPlaying: () => _controller.isPlaying,
  );
  final GlobalKey _stageKey = GlobalKey();
  final EpisodeFollower _follower = EpisodeFollower();
  bool _fullscreen = false, _descending = false;
  final ResumeAsker _asker = ResumeAsker();
  LoadedEpisode? _announced;

  @override
  void initState() {
    super.initState();
    final returned = _returned;
    _controller.addListener(_onChange);
    if (!returned) return unawaited(_controller.load());
    _announced = _controller.loaded;
    _controls.follow(_controller.session?.engine.snapshot);
  }

  @override
  void didUpdateWidget(WatchScreen old) {
    super.didUpdateWidget(old);
    if (widget.online && !old.online) _controller.comeBack();
  }

  void _onChange() {
    _asker.follow(() => context, () => mounted, _controller);
    _hold.awake.follow(_controller.session?.engine.snapshot);
    if (widget.shelf.away == null) {
      _follower.follow(_controller.current, _controller.units);
    }
    final loaded = _controller.loaded;
    if (loaded == null || identical(loaded, _announced)) return;
    _announced = loaded;
    _controls.follow(_controller.session?.engine.snapshot);
    widget.shelf.onEpisode?.call();
    if (loaded.switchedFrom != null && mounted) announceSwitch(context);
  }

  void _goBack() =>
      _fullscreen ? _setFullscreen(false) : Navigator.of(context).maybePop();

  Future<void> _setFullscreen(bool on) async {
    setState(() => _fullscreen = on);
    await (on ? widget.fullscreen.enter() : widget.fullscreen.exit());
  }

  @override
  void dispose() {
    _controller.removeListener(_onChange);
    _hold.end();
    _controls.dispose();
    _follower.dispose();
    if (_fullscreen) widget.fullscreen.exit();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_fullscreen,
    onPopInvokedWithResult: (didPop, _) =>
        didPop ? null : _setFullscreen(false),
    child: ListenableBuilder(
      listenable: Listenable.merge([_controller, _controls, _hold.mini]),
      builder: (context, child) {
        final filled = _fullscreen || _controller.inPip;
        fillFrame(context, filled: filled);
        return WatchKeys(
          controller: _controller,
          fullscreen: _fullscreen,
          onFullscreen: () => _setFullscreen(!_fullscreen),
          onInteract: _controls.interacted,
          child: WatchLayout(
            filled: filled,
            stage: _stage(),
            panel: _follower.scroll,
            parts: _details().partsFor(context),
          ),
        );
      },
    ),
  );

  WatchDetails _details() => WatchDetails(
    controller: _controller,
    infos: widget.episodeInfos,
    art: widget.episodeArt ?? widget.request.coverUrl,
    shelf: widget.shelf,
    playing: _follower.playing,
    descending: _descending,
    onLeave: _hold.leave,
    onToggleOrder: () => setState(() => _descending = !_descending),
  );

  Widget _stage() => WatchStage(
    key: _stageKey,
    controller: _controller,
    controls: _controls,
    request: widget.request,
    infos: widget.episodeInfos,
    settings: widget.settings,
    fullscreen: _fullscreen,
    year: widget.shelf.year,
    onFullscreen: () => _setFullscreen(!_fullscreen),
    onBack: _goBack,
    servers: WatchServers(
      controller: _controller,
      names: widget.sourceNames,
      summaries: widget.sourceSummaries,
      linked: widget.linkedSources,
    ),
    pip: _hold.pip,
    away: _hold.away,
    onEpisodes: () => _details().showAll(context),
  );
}
