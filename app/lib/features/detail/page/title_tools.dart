import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart' show LucideIcons;

import '../../../core/routes.dart';
import '../../../core/theme/app_icons.dart';
import '../../../widgets/anchored_menu.dart';
import '../../../widgets/joined_buttons.dart';

const _mainMinWidth = 240.0;
const trailerLabel = 'Tonton trailer';
const moreLabel = 'Lihat selengkapnya';
const waitingLabel = 'Memuat...';

typedef TitleMenuItem = ({String label, VoidCallback onTap});

@immutable
class TitleTools {
  const TitleTools({
    required this.label,
    required this.isBook,
    required this.onPlay,
    required this.saved,
    required this.onSave,
    this.menu = const [],
  }) : _icon = null;

  const TitleTools.waiting({required this.isBook})
    : label = waitingLabel,
      onPlay = null,
      saved = false,
      onSave = null,
      menu = const [],
      _icon = null;

  const TitleTools.withoutVideo({
    required this.isBook,
    required VoidCallback? onTrailer,
    required VoidCallback onMore,
    required this.saved,
    required this.onSave,
    this.menu = const [],
  }) : label = onTrailer == null ? moreLabel : trailerLabel,
       onPlay = onTrailer ?? onMore,
       _icon = onTrailer == null ? LucideIcons.arrowDown : AppIcons.play;

  final IconData? _icon;
  final String label;
  final bool isBook;
  final VoidCallback? onPlay;
  final bool saved;
  final VoidCallback? onSave;
  final List<TitleMenuItem> menu;

  IconData get icon => _icon ?? (isBook ? AppIcons.book : AppIcons.play);
  IconData get saveIcon => saved ? AppIcons.bookmarkOn : AppIcons.bookmark;
  String get saveLabel => saved ? 'Hapus dari Koleksi' : 'Simpan ke Koleksi';
}

Future<void> openTitleMenu(BuildContext anchor, TitleTools tools) async {
  final picked = await showAnchoredMenu<TitleMenuItem>(
    anchor,
    label: 'Lainnya',
    choices: [
      for (final item in tools.menu)
        (value: item, label: item.label, chosen: false),
    ],
  );
  picked?.onTap();
}

void leavePage(BuildContext context) =>
    context.canPop() ? context.pop() : context.go(Routes.home);

class WideTitleTools extends StatefulWidget {
  const WideTitleTools({super.key, required this.tools});

  final TitleTools tools;

  @override
  State<WideTitleTools> createState() => _WideTitleToolsState();
}

class _WideTitleToolsState extends State<WideTitleTools> {
  final GlobalKey _more = GlobalKey(debugLabel: 'title-more');

  TitleTools get tools => widget.tools;

  @override
  Widget build(BuildContext context) => JoinedButtons(
    mainMinWidth: _mainMinWidth,
    main: (
      key: const Key('title-play'),
      label: tools.label,
      icon: tools.icon,
      onTap: tools.onPlay,
    ),
    sides: [
      (
        key: const Key('title-save'),
        label: tools.saveLabel,
        icon: tools.saveIcon,
        on: tools.saved,
        onTap: tools.onSave,
      ),
      if (tools.menu.isNotEmpty)
        (
          key: _more,
          label: 'Lainnya',
          icon: AppIcons.more,
          on: false,
          onTap: () => openTitleMenu(_more.currentContext!, tools),
        ),
    ],
  );
}
