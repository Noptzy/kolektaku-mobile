import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/library.dart';
import '../../widgets/shelf.dart';
import 'resume_tile.dart';

const _phoneShare = 0.68;

class ResumeRail extends StatelessWidget {
  const ResumeRail({
    super.key,
    required this.items,
    required this.onOpen,
    required this.onHold,
    this.title = 'Lanjutkan',
    this.onAll,
    this.dimmedOf,
  });

  final List<ProgressDto> items;
  final ValueChanged<ProgressDto> onOpen;
  final ValueChanged<ProgressDto> onHold;
  final String title;
  final VoidCallback? onAll;
  final bool Function(ProgressDto item)? dimmedOf;

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final width = room.wide
        ? room.openedWidth
        : math.min(
            room.openedWidth,
            MediaQuery.sizeOf(context).width * _phoneShare,
          );
    return Shelf(
      title: title,
      onAll: onAll,
      height: resumeTileHeight(width, MediaQuery.textScalerOf(context)),
      itemCount: items.length,
      itemBuilder: (context, index) => SizedBox(
        width: width,
        child: ResumeTile(
          progress: items[index],
          dimmed: dimmedOf?.call(items[index]) ?? false,
          onTap: () => onOpen(items[index]),
          onHold: () => onHold(items[index]),
        ),
      ),
    );
  }
}
