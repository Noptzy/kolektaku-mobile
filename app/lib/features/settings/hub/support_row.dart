import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../platform/url_opener.dart';
import '../parts/setting_group.dart';
import 'hub_rows.dart';

const supportPage = 'https://saweria.co/noptzy';

class SupportRow extends ConsumerWidget {
  const SupportRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingGroup(
    children: [
      HubRow(
        key: const Key('support-row'),
        lead: Icon(
          LucideIcons.heart,
          size: 24,
          color: ShadTheme.of(context).colorScheme.primary,
        ),
        title: 'Dukung developer',
        note: 'Lewat Saweria',
        onTap: () => ref.read(urlOpenerProvider).open(supportPage),
      ),
    ],
  );
}
