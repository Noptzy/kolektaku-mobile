import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_tokens.dart';
import '../../../core/theme/screen_room.dart';
import '../hub/hub_wide.dart';
import '../parts/even_column.dart';
import '../parts/setting_spot.dart';
import '../setting_id.dart';
import '../settings_pages.dart';
import 'look_reset.dart';
import 'page_content.dart';

const _twoColumns = 660.0;
const _between = 24.0;
const _enterTime = Duration(milliseconds: 260);
const _enterShift = 14.0;

class SettingsWide extends StatefulWidget {
  const SettingsWide({super.key, required this.page, this.spot});

  final SettingsPage page;
  final SettingId? spot;

  @override
  State<SettingsWide> createState() => _SettingsWideState();
}

class _SettingsWideState extends State<SettingsWide> {
  final FocusNode _search = FocusNode();
  late SettingsPage _page = widget.page;
  late SettingSignal? _signal = signalFor(widget.spot, 1);
  bool _down = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _show(SettingsPage page, [SettingId? spot]) => setState(() {
    _down = page.index >= _page.index;
    _page = page;
    _signal = signalFor(spot, (_signal?.turn ?? 0) + 1);
  });

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final width = MediaQuery.sizeOf(context).width;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true):
            _search.requestFocus,
      },
      child: Focus(
        autofocus: true,
        child: ColoredBox(
          color: ShadTheme.of(context).colorScheme.background,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(room.left, 20, room.right, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _between,
                children: [
                  SizedBox(
                    width: (width * 0.21).clamp(232, 300),
                    child: HubWide(
                      page: _page,
                      focus: _search,
                      onPage: _show,
                      onSpot: (id) => _show(id.page, id),
                    ),
                  ),
                  Expanded(
                    child: SettingSpot(
                      signal: _signal,
                      child: _Entering(
                        key: ValueKey(_page),
                        down: _down,
                        child: _Content(page: _page),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Entering extends StatelessWidget {
  const _Entering({super.key, required this.down, required this.child});

  final bool down;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(
      begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0,
      end: 1,
    ),
    duration: _enterTime,
    curve: Motion.out,
    builder: (context, at, child) => Opacity(
      opacity: at,
      child: Transform.translate(
        offset: Offset(0, _enterShift * (down ? 1 : -1) * (1 - at)),
        child: child,
      ),
    ),
    child: child,
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.page});

  final SettingsPage page;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final body = settingsBodyOf(page);
      final two = box.maxWidth >= _twoColumns;
      final screen = MediaQuery.sizeOf(context).height;
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Spacing.lg,
          children: [
            SizedBox(
              height: wideStageHeight(page, screen, two: two),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  settingsStageOf(page, roomy: true),
                  if (page == SettingsPage.watching)
                    const Positioned(
                      left: 18,
                      top: 50,
                      child: SubtitleLookReset(),
                    ),
                ],
              ),
            ),
            if (two)
              for (final (left, right) in body.pairs)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Spacing.md,
                    children: [
                      Expanded(child: left),
                      Expanded(child: right),
                    ],
                  ),
                )
            else
              EvenColumn(spacing: Spacing.lg, children: body.groups),
          ],
        ),
      );
    },
  );
}
