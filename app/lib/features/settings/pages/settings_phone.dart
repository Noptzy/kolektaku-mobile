import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/routes.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/touch_feel.dart';
import '../parts/setting_spot.dart';
import '../setting_id.dart';
import '../settings_pages.dart';
import '../stage/stage_frame.dart';
import 'look_reset.dart';
import 'page_content.dart';

const _barHeight = 64.0;
const _fade = 22.0;
const _underStage = 28.0;
const _shortScreen = 560.0;

class SettingsPhone extends StatelessWidget {
  const SettingsPhone({super.key, required this.page, this.spot});

  final SettingsPage page;
  final SettingId? spot;

  @override
  Widget build(BuildContext context) {
    final body = settingsBodyOf(page);
    final short = MediaQuery.sizeOf(context).height < _shortScreen;
    final stage = _Stage(page: page);
    final groups = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 28,
      children: body.groups,
    );
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Bar(title: page.title),
            Expanded(
              child: SettingSpot(
                signal: signalFor(spot, 1),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          Spacing.screenGutter,
                          short ? 0 : phoneStageHeight + _underStage,
                          Spacing.screenGutter,
                          48 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: short
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: _underStage,
                                children: [stage, groups],
                              )
                            : groups,
                      ),
                    ),
                    if (!short)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: _Pinned(child: stage),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pinned extends StatelessWidget {
  const _Pinned({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ground = ShadTheme.of(context).colorScheme.background;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: ground,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.screenGutter,
            ),
            child: child,
          ),
        ),
        IgnorePointer(
          child: Container(
            height: _fade,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [ground, ground.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({required this.page});

  final SettingsPage page;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: phoneStageHeight,
    child: Stack(
      fit: StackFit.expand,
      children: [
        settingsStageOf(page, roomy: false),
        if (page == SettingsPage.watching)
          const Positioned(left: 12, top: 44, child: SubtitleLookReset()),
      ],
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return SizedBox(
      height: _barHeight,
      child: Row(
        spacing: Spacing.xs,
        children: [
          const SizedBox(width: 0),
          TouchFeel(
            key: const Key('settings-back'),
            label: 'Kembali',
            onTap: () =>
                context.canPop() ? context.pop() : context.go(Routes.settings),
            builder: (context, {required pressed, required hovered}) =>
                SizedBox.square(
                  dimension: Sizes.touchTarget,
                  child: Icon(
                    AppIcons.back,
                    size: 24,
                    color: scheme.foreground,
                  ),
                ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: words(
                  22,
                  28,
                  weight: 650,
                  spacing: -0.2,
                  color: scheme.foreground,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
