import 'package:flutter/widgets.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/glass_tokens.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/bar_flight.dart';
import '../../../widgets/busy_ring.dart';
import '../../../widgets/glass_surface.dart';
import 'main_pill.dart';
import 'title_tools.dart';
import 'tool_icon.dart';

const phoneToolsHeight = 64.0;
const _tightIconRoom = 44.0;
const _top = 8.0;
const _noMark = Color(0x00000000);

class GlassBackButton extends StatelessWidget {
  const GlassBackButton({super.key});

  @override
  Widget build(BuildContext context) => BusyRing(
    busy: ToolsBusy.of(context),
    radius: toolIconRoom / 2,
    child: GlassSurface(
      radius: BorderRadius.circular(toolIconRoom / 2),
      child: ToolIcon(
        icon: AppIcons.back,
        label: 'Kembali',
        width: toolIconRoom,
        onTap: () => leavePage(context),
      ),
    ),
  );
}

class PhoneTitleTools extends StatelessWidget implements BarFace {
  const PhoneTitleTools({super.key, required this.tools});

  final TitleTools tools;

  bool get _tight => tools.menu.isNotEmpty;
  double get _room => _tight ? _tightIconRoom : toolIconRoom;
  double get _side => _tight ? 6 : 8;
  double get _gap => _tight ? 0 : 4;

  @override
  Widget bare(BuildContext context) => _row(context, _noMark);

  @override
  Rect markIn(BuildContext context, Size size) => Rect.fromLTRB(
    _side + 2 * (_room + _gap),
    _top,
    size.width - _side - (_tight ? _room + _gap : 0),
    size.height - _top,
  );

  @override
  Widget build(BuildContext context) => BusyRing(
    busy: ToolsBusy.of(context),
    radius: phoneToolsHeight / 2,
    child: GlassSurface(
      radius: BorderRadius.circular(phoneToolsHeight / 2),
      child: MediaQuery.disableAnimationsOf(context)
          ? _row(context, null)
          : AnimatedSize(
              duration: Motion.regular,
              curve: Motion.out,
              child: _row(context, null),
            ),
    ),
  );

  Widget _row(BuildContext context, Color? mark) => Padding(
    padding: EdgeInsets.symmetric(vertical: _top, horizontal: _side),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: _gap,
      children: [
        ToolIcon(
          icon: AppIcons.back,
          label: 'Kembali',
          width: _room,
          onTap: () => leavePage(context),
        ),
        ToolIcon(
          key: const Key('title-save'),
          icon: tools.saveIcon,
          label: tools.saveLabel,
          width: _room,
          selected: tools.saved,
          onTap: tools.onSave,
        ),
        Flexible(
          child: MainPill(
            key: const Key('title-play'),
            tools: tools,
            color: mark,
          ),
        ),
        if (_tight)
          Builder(
            builder: (anchor) => ToolIcon(
              key: const Key('title-more'),
              icon: AppIcons.more,
              label: 'Lainnya',
              width: _room,
              onTap: () => openTitleMenu(anchor, tools),
            ),
          ),
      ],
    ),
  );
}

class ToolsBusy extends InheritedWidget {
  const ToolsBusy({super.key, required this.busy, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ToolsBusy>()?.busy ?? false;

  final bool busy;

  @override
  bool updateShouldNotify(ToolsBusy old) => old.busy != busy;
}

class ToolsAnchor extends StatefulWidget {
  const ToolsAnchor({super.key, required this.child});

  final Widget child;

  @override
  State<ToolsAnchor> createState() => _ToolsAnchorState();
}

class _ToolsAnchorState extends State<ToolsAnchor> {
  final GlobalKey _bar = GlobalKey(debugLabel: 'title-bar');

  @override
  Widget build(BuildContext context) => _Anchor(bar: _bar, child: widget.child);
}

class _Anchor extends InheritedWidget {
  const _Anchor({required this.bar, required super.child});

  final GlobalKey bar;

  @override
  bool updateShouldNotify(_Anchor old) => old.bar != bar;
}

class PhoneToolsPlace extends StatelessWidget {
  const PhoneToolsPlace({super.key, required this.tools});

  final TitleTools tools;

  @override
  Widget build(BuildContext context) => Positioned(
    left: DockMetrics.sideInset,
    right: DockMetrics.sideInset,
    bottom: DockMetrics.gapAboveSystem + MediaQuery.paddingOf(context).bottom,
    child: Center(
      heightFactor: 1,
      child: BarHero(
        key: context.dependOnInheritedWidgetOfExactType<_Anchor>()?.bar,
        child: PhoneTitleTools(tools: tools),
      ),
    ),
  );
}
