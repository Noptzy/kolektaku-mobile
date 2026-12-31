import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/pesan_error.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/error.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/state_view.dart';
import 'picture_buttons.dart';
import 'quota_note.dart';
import 'scene_candidate_row.dart';
import '../../widgets/hairline_loader.dart';
import 'scene_launch.dart';
import 'scene_notifier.dart';
import 'scene_preview.dart';
import 'scene_start_view.dart';
import 'scene_state.dart';

const _widest = 640.0;
const _widestStart = 1080.0;

class SceneSearchScreen extends ConsumerStatefulWidget {
  const SceneSearchScreen({
    super.key,
    this.initialImage,
    this.openCamera = false,
  });

  final Uint8List? initialImage;
  final bool openCamera;

  @override
  ConsumerState<SceneSearchScreen> createState() => _SceneSearchScreenState();
}

class _SceneSearchScreenState extends ConsumerState<SceneSearchScreen> {
  @override
  void initState() {
    super.initState();
    final image = widget.initialImage;
    final notifier = ref.read(sceneSearchProvider.notifier);
    if (image != null) {
      Future.microtask(() => notifier.search(image));
    } else if (widget.openCamera) {
      Future.microtask(notifier.takePhoto);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sceneSearchProvider);
    final notifier = ref.read(sceneSearchProvider.notifier);
    ref.listen(sceneSearchProvider, (previous, next) {
      final launch = next.launch;
      if (launch == null || identical(launch, previous?.launch)) return;
      notifier.launched();
      launchScene(context, launch);
    });
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.only(right: _spare(context, state)),
          children: [
            const ScreenHeader(title: 'Cari dari gambar'),
            if (state.image case final image?) ScenePreview(image: image),
            ..._body(state, notifier),
          ],
        ),
      ),
    );
  }

  double _spare(BuildContext context, SceneSearchState state) {
    final widest = state.status == SceneStatus.idle ? _widestStart : _widest;
    final room = ScreenRoom.of(context);
    return math.max(
      0,
      MediaQuery.sizeOf(context).width - room.left - room.right - widest,
    );
  }

  List<Widget> _body(SceneSearchState state, SceneSearchNotifier notifier) {
    final theme = ShadTheme.of(context);
    return switch (state.status) {
      SceneStatus.idle => [
        SceneStartView(
          onCamera: notifier.takePhoto,
          onFiles: notifier.pickFromGallery,
          onSample: notifier.trySample,
          quotaLeft: state.quotaLeft,
        ),
      ],
      SceneStatus.searching || SceneStatus.opening => [
        _working(
          state.status == SceneStatus.searching
              ? 'Mencari adegan...'
              : 'Membuka adegan...',
        ),
      ],
      SceneStatus.failed => [_failure(state, notifier)],
      SceneStatus.notFound => [
        const SizedBox(
          height: 240,
          child: StateView.empty(
            title: 'Belum ketemu',
            message: 'Coba tangkapan layar yang lebih jelas.',
          ),
        ),
        PictureButtons(
          onCamera: notifier.takePhoto,
          onFiles: notifier.pickFromGallery,
        ),
        QuotaNote(left: state.quotaLeft),
      ],
      SceneStatus.candidates => [
        ..._results(state, notifier, theme),
        QuotaNote(left: state.quotaLeft),
      ],
    };
  }

  Widget _working(String message) {
    return Padding(
      padding: const EdgeInsets.all(Spacing.xl),
      child: Column(
        spacing: Spacing.md,
        children: [HairlineLoader(kind: HairlineKind.lupa, message: message)],
      ),
    );
  }

  Widget _failure(SceneSearchState state, SceneSearchNotifier notifier) {
    final error = state.error;
    return SizedBox(
      height: 360,
      child: error is BridgeError
          ? ErrorStateView(error: error, onRetry: notifier.retry)
          : StateView.error(
              title: 'Ada yang tidak beres',
              message: 'Pencarian gambar belum bisa dijalankan.',
              actionLabel: 'Coba lagi',
              onAction: notifier.retry,
            ),
    );
  }

  List<Widget> _results(
    SceneSearchState state,
    SceneSearchNotifier notifier,
    ShadThemeData theme,
  ) {
    final openError = state.openError;
    return [
      Padding(
        padding:
            ScreenRoom.of(context).sides +
            const EdgeInsets.symmetric(vertical: Spacing.sm),
        child: Text('Mungkin ini adegannya', style: theme.textTheme.large),
      ),
      if (openError is BridgeError)
        Padding(
          padding:
              ScreenRoom.of(context).sides +
              const EdgeInsets.symmetric(vertical: Spacing.sm),
          child: ShadAlert.destructive(
            description: Text(pesanError(openError)),
          ),
        ),
      for (final match in state.matches)
        SceneCandidateRow(
          match: match,
          best: match == state.best,
          onTap: () => notifier.choose(match),
        ),
    ];
  }
}
