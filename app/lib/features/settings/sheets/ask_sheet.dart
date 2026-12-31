import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../parts/setting_links.dart';
import 'settings_sheet.dart';

class SheetText extends StatelessWidget {
  const SheetText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Text(
      text,
      style: words(
        14,
        20,
        color: ShadTheme.of(context).colorScheme.mutedForeground,
      ),
    ),
  );
}

Future<bool> askFirst(
  BuildContext context, {
  required String title,
  required String message,
  required String agree,
}) async {
  final agreed = await showSettingsSheet<bool>(
    context: context,
    title: title,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.lg,
      children: [
        Flexible(child: SingleChildScrollView(child: SheetText(message))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: Spacing.sm,
            children: [
              SmallButton(
                key: const Key('confirm-cancel'),
                label: 'Batal',
                onTap: () => Navigator.of(sheet).pop(false),
              ),
              SmallButton(
                key: const Key('confirm-ok'),
                label: agree,
                strong: true,
                onTap: () => Navigator.of(sheet).pop(true),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return agreed ?? false;
}
