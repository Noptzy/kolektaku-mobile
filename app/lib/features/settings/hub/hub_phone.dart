import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/dock_inset.dart';
import '../parts/setting_group.dart';
import '../settings_pages.dart';
import 'hub_rows.dart';
import 'hub_summary.dart';
import 'search_box.dart';
import 'search_results.dart';
import 'support_row.dart';

class HubPhone extends ConsumerStatefulWidget {
  const HubPhone({super.key});

  @override
  ConsumerState<HubPhone> createState() => _HubPhoneState();
}

class _HubPhoneState extends ConsumerState<HubPhone> {
  final TextEditingController _typed = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _typed.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _clear() {
    _typed.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: ShadTheme.of(context).colorScheme.background,
    child: SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          Spacing.screenGutter,
          Spacing.xl,
          Spacing.screenGutter,
          Spacing.xl + DockInset.of(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            const SettingsTitle(),
            SettingSearchBox(
              controller: _typed,
              focus: _focus,
              onClear: _clear,
            ),
            ValueListenableBuilder(
              valueListenable: _typed,
              builder: (context, typed, _) => typed.text.trim().isEmpty
                  ? const _Places()
                  : SettingResults(
                      typed: typed.text.trim(),
                      onPick: (id) => context.push(settingPath(id)),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class SettingsTitle extends StatelessWidget {
  const SettingsTitle({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      'Pengaturan',
      maxLines: 1,
      style: words(
        40,
        44,
        weight: 750,
        spacing: -1.4,
        color: ShadTheme.of(context).colorScheme.foreground,
      ),
    ),
  );
}

class _Places extends ConsumerWidget {
  const _Places();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.lg,
      children: [
        SettingGroup(
          children: [
            for (final page in SettingsPage.shown)
              HubRow(
                key: Key('settings-row-${page.slug}'),
                lead: Icon(page.icon, size: 24, color: scheme.foreground),
                title: page.title,
                note: ref.watch(hubSummaryProvider(page)),
                onTap: () => context.push(page.path),
              ),
          ],
        ),
        const OfflineGroup(),
        const SupportRow(),
        const ReleaseRow(),
      ],
    );
  }
}
