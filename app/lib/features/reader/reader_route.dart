import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/screen_room.dart';
import '../../data/providers/settings_providers.dart';
import 'read_request.dart';
import 'reader_look.dart';
import 'reader_screen.dart';

class ReaderRoute extends ConsumerWidget {
  const ReaderRoute({
    super.key,
    required this.request,
    required this.autoContinue,
  });

  final ReadRequest request;
  final bool autoContinue;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ReaderScreen(
    request: request,
    autoContinue: autoContinue,
    look: readerLookOf(
      ref.watch(currentSettingsProvider),
      wide: ScreenRoom.of(context).wide,
    ),
  );
}
