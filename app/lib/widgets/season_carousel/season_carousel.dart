import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../column_snap.dart';
import '../row_arrows.dart';
import '../section_box.dart';
import 'season_slide.dart';
import 'slots.dart';

const _phone = (target: 132.0, medium: 0.6, small: 0.3);
const _roomy = (target: 176.0, medium: 0.6, small: 0.3);
const _artAspect = 4 / 5;
const _stretchFrom = 1180.0;
const _stretchMost = 460.0;
const _stretchArt = 230.0;
const _stretchFace = Alignment(0, -0.44);
const _settle = Curves.easeOutCubic;

class SeasonCarousel<T> extends StatefulWidget {
  const SeasonCarousel({
    super.key,
    required this.options,
    required this.selected,
    required this.onPicked,
    this.title = 'Musim',
    this.sides,
  });

  final List<SeasonOption<T>> options;
  final T selected;
  final ValueChanged<T> onPicked;
  final String title;
  final EdgeInsets? sides;

  @override
  State<SeasonCarousel<T>> createState() => _SeasonCarouselState<T>();
}

class _SeasonCarouselState<T> extends State<SeasonCarousel<T>> {
  final ScrollController _row = ScrollController();
  RowReach _reach = const RowReach();
  SlidePlan? _plan;

  int get _chosen => max(
    0,
    widget.options.indexWhere((option) => option.value == widget.selected),
  );

  @override
  void initState() {
    super.initState();
    _revealLater(jump: true);
  }

  @override
  void didUpdateWidget(SeasonCarousel<T> old) {
    super.didUpdateWidget(old);
    final grew = old.options.length != widget.options.length;
    if (grew || old.selected != widget.selected) _revealLater(jump: grew);
  }

  @override
  void dispose() {
    _row.dispose();
    super.dispose();
  }

  void _revealLater({required bool jump}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final plan = _plan;
        if (!mounted || plan == null || !_row.hasClients) return;
        final to = min(_chosen, plan.steps) * plan.pitch;
        final still = jump || MediaQuery.disableAnimationsOf(context);
        if (still) return _row.jumpTo(to);
        _row.animateTo(to, duration: Motion.regular, curve: _settle);
      });

  bool _heard(Notification notice) {
    final metrics = rowMetricsOf(notice);
    if (metrics == null) return false;
    final reach = RowReach.of(metrics);
    if (reach != _reach && mounted) setState(() => _reach = reach);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    return SectionBox(
      title: widget.title,
      sides: widget.sides,
      tools: [
        if (wide && _plan != null && _reach.needed)
          RowArrows(title: widget.title, reach: _reach, controller: _row),
      ],
      child: LayoutBuilder(
        builder: (context, box) {
          final sizes = wide ? _roomy : _phone;
          final plan = planSlides(box.maxWidth, widget.options.length, sizes);
          _plan = plan;
          return plan == null
              ? _still(context, box.maxWidth, sizes)
              : _moving(context, plan);
        },
      ),
    );
  }

  SeasonSlide<T> _slide(
    int index, {
    required Size art,
    double wordsLight = 1,
    Alignment alignment = Alignment.center,
  }) {
    final option = widget.options[index];
    return SeasonSlide<T>(
      key: Key('season-${option.value}'),
      option: option,
      selected: option.value == widget.selected,
      artSize: art,
      wordsLight: wordsLight,
      alignment: alignment,
      onTap: () => option.value == widget.selected
          ? null
          : widget.onPicked(option.value),
    );
  }

  Widget _still(BuildContext context, double room, SlideSizes sizes) {
    final count = widget.options.length;
    final stretch =
        ScreenRoom.of(context).wide &&
        MediaQuery.sizeOf(context).width >= _stretchFrom;
    final share = (room - slideGap * (count - 1)) / count;
    final width = stretch ? min(_stretchMost, share) : min(sizes.target, room);
    final art = Size(width, stretch ? _stretchArt : width / _artAspect);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: slideGap,
      children: [
        for (var index = 0; index < count; index++)
          SizedBox(
            width: width,
            child: _slide(
              index,
              art: art,
              alignment: stretch ? _stretchFace : Alignment.center,
            ),
          ),
      ],
    );
  }

  Widget _moving(BuildContext context, SlidePlan plan) {
    final art = Size(plan.large, plan.large / _artAspect);
    return SizedBox(
      height: art.height + slideWordsHeight(MediaQuery.textScalerOf(context)),
      child: NotificationListener<Notification>(
        onNotification: _heard,
        child: SingleChildScrollView(
          controller: _row,
          scrollDirection: Axis.horizontal,
          physics: ColumnSnap(step: plan.pitch),
          child: SizedBox(
            width: plan.width + plan.steps * plan.pitch,
            child: ListenableBuilder(
              listenable: _row,
              builder: (context, _) => Stack(
                children: [
                  for (var index = 0; index < widget.options.length; index++)
                    ?_placed(plan, index, art),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _placed(SlidePlan plan, int index, Size art) {
    final offset = _row.hasClients && _row.position.hasPixels ? _row.offset : 0;
    final slot = slotOf(plan, index, offset / plan.pitch);
    if (slot == null || slot.size <= 1) return null;
    final light = (slot.size - plan.thin) / (plan.large - plan.thin);
    return Positioned(
      left: offset + slot.left,
      width: slot.size,
      top: 0,
      bottom: 0,
      child: _slide(index, art: art, wordsLight: light.clamp(0, 1)),
    );
  }
}
