import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'core/router.dart';
import 'core/theme/accent_palette.dart';
import 'core/theme/accent_preview_provider.dart';
import 'data/providers/settings_providers.dart';
import 'features/scene_search/share_listener.dart';
import 'features/watch/mini/mini_player_host.dart';
import 'features/watch/mini/refresh_watched.dart';
import 'widgets/back_keys.dart';
import 'widgets/drag_scroll.dart';
import 'widgets/glass_choice.dart';
import 'widgets/swipe_toast_host.dart';
import 'widgets/toast_place.dart';
import 'core/theme/kolektaku_theme.dart';

class KolektakuApp extends ConsumerWidget {
  const KolektakuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(currentSettingsProvider);
    final preview = ref.watch(accentPreviewProvider);
    final accent = preview ?? accentColorFromSettings(settings.accent);
    return ShadApp.router(
      title: 'Kolektaku',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const DragScroll(),
      themeMode: ThemeMode.dark,
      darkTheme: kolektakuDarkTheme(accent: accent),
      routerConfig: kolektakuRouter,
      builder: (context, child) => GlassChoice(
        on: settings.glassEffect,
        child: BackKeys(
          onBack: kolektakuRouter.routerDelegate.popRoute,
          child: ShareListener(
            router: kolektakuRouter,
            child: SwipeToastHost(
              dismissOn: kolektakuRouter.routerDelegate,
              child: ToastPlace(
                child: MiniPlayerHost(
                  router: kolektakuRouter,
                  onClosed: () => refreshWatched(ref),
                  child: child!,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
