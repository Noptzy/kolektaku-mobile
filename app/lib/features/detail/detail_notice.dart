import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';

class DetailNotice extends StatelessWidget {
  const DetailNotice({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        0,
        Spacing.screenGutter,
        Spacing.lg,
      ),
      child: ShadAlert(
        key: const Key('detail-notice'),
        description: Text(text),
      ),
    );
  }
}
