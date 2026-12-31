import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/glass_surface.dart';
import 'reader_button.dart';
import 'reader_range.dart';

const _plate = BorderRadius.all(Radius.circular(28));
const _widestName = 420.0;
const _widestFoot = 520.0;

class ReaderHead extends StatelessWidget {
  const ReaderHead({
    super.key,
    required this.title,
    required this.chapter,
    required this.onBack,
    required this.onLook,
    this.onChapters,
    this.tools = const [],
  });

  final List<Widget> tools;
  final String title;
  final String chapter;
  final VoidCallback onBack;
  final VoidCallback onLook;
  final VoidCallback? onChapters;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Flexible(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: ScreenRoom.of(context).wide
                ? _widestName
                : double.infinity,
          ),
          child: GlassSurface(
            radius: _plate,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 20, 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  ReaderButton(
                    key: const Key('back'),
                    icon: AppIcons.back,
                    label: 'Kembali',
                    onTap: onBack,
                  ),
                  Flexible(child: _names(context)),
                ],
              ),
            ),
          ),
        ),
      ),
      GlassSurface(
        radius: _plate,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...tools,
              if (onChapters != null)
                ReaderButton(
                  key: const Key('chapters'),
                  icon: AppIcons.menu,
                  label: 'Daftar chapter',
                  onTap: onChapters,
                ),
              ReaderButton(
                key: const Key('reader-look'),
                icon: AppIcons.settings,
                label: 'Tampilan baca',
                onTap: onLook,
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _names(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: words(16, 20, weight: 500, color: scheme.foreground),
        ),
        Text(
          chapter,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: words(12, 16, weight: 500, color: scheme.mutedForeground),
        ),
      ],
    );
  }
}

class ReaderFoot extends StatelessWidget {
  const ReaderFoot({
    super.key,
    required this.counter,
    required this.page,
    required this.total,
    required this.onSeek,
    this.onPrevious,
    this.onNext,
    this.said,
  });

  final String Function(int page)? said;
  final String counter;
  final int page;
  final int total;
  final ValueChanged<int> onSeek;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _widestFoot),
      child: GlassSurface(
        radius: _plate,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            spacing: 6,
            children: [
              ReaderButton(
                key: const Key('previous-chapter'),
                icon: AppIcons.previous,
                label: 'Chapter sebelumnya',
                onTap: onPrevious,
              ),
              Expanded(
                child: ReaderRange(
                  key: const Key('reader-range'),
                  page: page,
                  total: total,
                  said: said,
                  onSeek: onSeek,
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 52),
                child: Text(
                  counter,
                  key: const Key('page-counter'),
                  textAlign: TextAlign.center,
                  style: words(
                    12,
                    16,
                    weight: 500,
                    spacing: 0.5,
                    even: true,
                    color: ShadTheme.of(context).colorScheme.foreground,
                  ),
                ),
              ),
              ReaderButton(
                key: const Key('next-chapter'),
                icon: AppIcons.next,
                label: 'Chapter berikutnya',
                onTap: onNext,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
