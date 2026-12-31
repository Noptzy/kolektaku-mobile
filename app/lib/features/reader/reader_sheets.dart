import 'package:flutter/widgets.dart';

import '../../src/rust/dto/stream.dart';
import '../../widgets/poster.dart';
import 'page_heights.dart';
import 'page_image.dart';
import 'reader_look.dart';
import 'reader_pages.dart' show DividerBuilder;
import 'sheet_zoom.dart';
import 'spread_plan.dart';

const _air = 12.0;
const _fold = 0.07;
const _foldShade = Color(0x38000000);
const _clear = Color(0x00000000);

class ReaderSheets extends StatefulWidget {
  const ReaderSheets({
    super.key,
    required this.chapters,
    required this.spreads,
    required this.look,
    required this.pages,
    required this.imageFor,
    required this.dividerAt,
    required this.onTurned,
  });

  final List<ChapterViewDto> chapters;
  final List<Spread> spreads;
  final ReaderLook look;
  final PageController pages;
  final PageImageFactory imageFor;
  final DividerBuilder dividerAt;
  final ValueChanged<int> onTurned;

  @override
  State<ReaderSheets> createState() => _ReaderSheetsState();
}

class _ReaderSheetsState extends State<ReaderSheets> {
  bool _zoomed = false;
  int _turns = 0;

  void _hold(bool zoomed) {
    final pages = widget.pages;
    if (zoomed && pages.hasClients) {
      final place = pages.page ?? 0;
      if (place != place.roundToDouble()) pages.jumpToPage(place.round());
    }
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  @override
  Widget build(BuildContext context) =>
      SheetZoom(turns: _turns, onZoomed: _hold, child: _pager());

  Widget _pager() => PageView.builder(
    key: ValueKey((widget.chapters.first, widget.look)),
    controller: widget.pages,
    reverse: widget.look.back,
    allowImplicitScrolling: true,
    physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
    itemCount: widget.spreads.length,
    onPageChanged: (index) {
      setState(() {
        _zoomed = false;
        _turns++;
      });
      widget.onTurned(index);
    },
    itemBuilder: (context, index) => _sheet(widget.spreads[index]),
  );

  Widget _sheet(Spread spread) {
    if (spread.isDivider) return widget.dividerAt(spread.chapter);
    final slots = [
      for (var slot = 0; slot < widget.look.each; slot++)
        slot < spread.count ? _page(spread, spread.first + slot) : null,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: _air),
      child: slots.length == 1
          ? Center(child: slots.single)
          : _pair(widget.look.back ? slots.reversed.toList() : slots),
    );
  }

  Widget _pair(List<Widget?> slots) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (side, page) in slots.indexed)
        Expanded(
          child: Align(
            alignment: side == 0 ? Alignment.centerRight : Alignment.centerLeft,
            child: page == null
                ? null
                : DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: _foldOn(left: side == 1),
                    child: page,
                  ),
          ),
        ),
    ],
  );

  Decoration _foldOn({required bool left}) => BoxDecoration(
    gradient: LinearGradient(
      begin: left ? Alignment.centerLeft : Alignment.centerRight,
      end: left ? Alignment.centerRight : Alignment.centerLeft,
      colors: const [_foldShade, _clear],
      stops: const [0, _fold],
    ),
  );

  Widget _page(Spread spread, int index) {
    final view = widget.chapters[spread.chapter];
    final screen = MediaQuery.sizeOf(context).width / widget.look.each;
    return PageImage(
      key: ValueKey('${view.unit.id}#$index'),
      provider: widget.imageFor(
        view.pages[index],
        decodeWidth(screen, MediaQuery.devicePixelRatioOf(context)),
      ),
      aspect: fallbackPageAspect,
      onAspect: (_) {},
    );
  }
}
