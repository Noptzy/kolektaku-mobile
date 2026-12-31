import 'package:flutter/widgets.dart';

import '../../src/rust/dto/media.dart';
import '../watch/episodes_sheet.dart';
import 'read_request.dart';
import 'reader_chapters.dart';
import 'reader_controller.dart';

String readerTitle(ReadRequest request, double chapter) =>
    '${request.title}  ·  ${episodeTag(MediaKindDto.manga, chapter)}';

Future<void> showReaderChapters(
  BuildContext context,
  ReaderController controller,
) => showChapterPanel(
  context,
  units: controller.units,
  current: controller.current,
  onPick: controller.goTo,
);
