import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../src/rust/dto/sources.dart';
import '../detail/episode_info_map.dart' show numberBadge;
import '../detail/episode_window.dart' show unitAfter;
import '../reader/chapter_divider.dart';
import '../reader/reader_button.dart';
import '../reader/reader_glass_bars.dart';
import 'novel_controller.dart';

const _quiet = 0.72;

Widget novelDivider(
  BuildContext context,
  NovelController controller,
  int chapter, {
  required Color ink,
}) {
  final stack = controller.chapters;
  final after = chapter < stack.length - 1
      ? unitAfter(controller.units, stack[chapter].unit.number)
      : controller.afterStack;
  final theme = ShadTheme.of(context);
  final divider = ChapterDivider(
    current: stack[chapter].unit.number,
    next: after,
    kind: controller.dividerKind(chapter),
    onContinue: () => controller.extend(manual: true),
    onRetry: () => controller.extend(manual: true),
  );
  return ShadTheme(
    data: theme.copyWith(
      textTheme: theme.textTheme.copyWith(
        large: theme.textTheme.large.copyWith(color: ink),
        muted: theme.textTheme.muted.copyWith(
          color: ink.withValues(alpha: _quiet),
        ),
      ),
    ),
    child: divider,
  );
}

String? translationCaption(NovelController controller) {
  if (!controller.hasTranslation) return null;
  return controller.showOriginal ? 'Teks asli' : 'Diterjemahkan otomatis';
}

String novelCaption(NovelController controller) => [
  'Chapter ${numberBadge(controller.current)}',
  ?translationCaption(controller),
].join(' · ');

int novelPercent(int block, int total) =>
    total <= 1 ? 100 : (block / (total - 1) * 100).round().clamp(0, 100);

Widget novelHead(
  NovelController controller, {
  required VoidCallback onBack,
  required VoidCallback onLook,
  required VoidCallback onChapters,
}) => ReaderHead(
  title: controller.request.title,
  chapter: novelCaption(controller),
  onBack: onBack,
  onLook: onLook,
  onChapters: controller.units.isEmpty ? null : onChapters,
  tools: [
    if (controller.hasTranslation)
      ReaderButton(
        key: const Key('toggle-original'),
        icon: LucideIcons.languages,
        label: controller.showOriginal
            ? 'Tampilkan terjemahan'
            : 'Tampilkan teks asli',
        onTap: controller.toggleOriginal,
      ),
  ],
);

Widget novelFoot(
  NovelController controller, {
  required ValueChanged<int> onSeek,
  required ValueChanged<UnitDto> onGo,
}) {
  final (previous, next) = (controller.previous, controller.next);
  final total = controller.total;
  return ReaderFoot(
    counter: '${novelPercent(controller.block, total)}%',
    page: controller.block,
    total: total,
    said: (block) => '${novelPercent(block, total)}% dibaca',
    onSeek: onSeek,
    onPrevious: previous == null ? null : () => onGo(previous),
    onNext: next == null ? null : () => onGo(next),
  );
}
