import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/screen_room.dart';
import '../../../data/providers/shell_hue_provider.dart';
import '../../../data/providers/title_hue_provider.dart';
import 'hero_frame.dart';
import 'hero_item.dart';
import 'hero_page.dart';
import 'hero_panel.dart';
import 'hero_picks.dart';

const _turnLength = Duration(milliseconds: 450);
const _loops = 500;

class HomeHero extends ConsumerStatefulWidget {
  const HomeHero({
    super.key,
    required this.items,
    required this.onOpen,
    required this.onPlay,
    this.autoPlay,
  });

  final List<HeroItem> items;
  final ValueChanged<HeroItem> onOpen;
  final ValueChanged<HeroItem> onPlay;
  final Duration? autoPlay;

  @override
  ConsumerState<HomeHero> createState() => _HomeHeroState();
}

class _HomeHeroState extends ConsumerState<HomeHero> {
  late final PageController _pages = PageController(
    initialPage: widget.items.length * _loops,
  );
  final GlobalKey _art = GlobalKey();
  late int _page = _pages.initialPage;
  Timer? _timer;

  int get _shown => _page % widget.items.length;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(HomeHero old) {
    super.didUpdateWidget(old);
    if (old.autoPlay != widget.autoPlay ||
        old.items.length != widget.items.length) {
      _arm();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _arm() {
    _timer?.cancel();
    _timer = null;
    final every = widget.autoPlay;
    if (every == null || widget.items.length < 2) return;
    _timer = Timer.periodic(every, (_) {
      if (!mounted || !TickerMode.valuesOf(context).enabled) return;
      if (!MediaQuery.disableAnimationsOf(context)) _turn(1);
    });
  }

  void _turn(int steps) {
    if (!_pages.hasClients || steps == 0 || widget.items.length < 2) return;
    final wanted = _page + steps;
    if (MediaQuery.disableAnimationsOf(context)) {
      return _pages.jumpToPage(wanted);
    }
    _pages.animateToPage(
      wanted,
      duration: _turnLength,
      curve: Curves.easeOutCubic,
    );
  }

  void _tint() {
    final cover = widget.items[_shown].card.coverUrl;
    final hue = cover == null ? null : ref.watch(titleHueProvider(cover)).value;
    if (hue == null || ref.read(homeHueProvider) == hue) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(homeHueProvider.notifier).show(hue);
    });
  }

  @override
  Widget build(BuildContext context) {
    _tint();
    final items = widget.items;
    final wide = ScreenRoom.of(context).wide;
    final item = items[_shown];
    void pick(int index) => _turn(index - _shown);
    return Listener(
      onPointerDown: (_) => _timer?.cancel(),
      onPointerUp: (_) => _arm(),
      onPointerCancel: (_) => _arm(),
      child: HeroFrame(
        art: PageView.builder(
          key: _art,
          controller: _pages,
          allowImplicitScrolling: items.length > 1,
          itemCount: items.length == 1 ? 1 : null,
          onPageChanged: (page) => setState(() => _page = page),
          itemBuilder: (context, page) => HeroPage(
            item: items[page % items.length],
            pages: _pages,
            page: page,
            wide: wide,
            onTap: () => widget.onOpen(items[page % items.length]),
          ),
        ),
        panel: HeroPanel(
          item: item,
          wide: wide,
          onOpen: () => widget.onOpen(item),
          onPlay: () => widget.onPlay(item),
          onSwipe: _turn,
        ),
        picks: items.length < 2
            ? null
            : wide
            ? HeroCovers(items: items, shown: _shown, onPick: pick)
            : HeroDots(items: items, shown: _shown, onPick: pick),
      ),
    );
  }
}
