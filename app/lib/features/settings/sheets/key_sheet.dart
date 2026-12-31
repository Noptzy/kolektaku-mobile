import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/pesan_error.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/gateway_providers.dart';
import '../../../platform/url_opener.dart';
import '../../../src/rust/dto/catalog_keys.dart';
import '../../../src/rust/error.dart';
import '../catalog_key_labels.dart';
import '../catalog_key_steps.dart';
import '../catalog_keys_provider.dart';
import '../parts/setting_links.dart';
import 'ask_sheet.dart';
import 'settings_sheet.dart';

Future<void> showKeySheet(BuildContext context, CatalogServiceDto service) =>
    showSettingsSheet<void>(
      context: context,
      title: 'Kunci ${catalogKeyCopy(service).title}',
      builder: (sheet) => _KeySheet(service: service),
    );

class _KeySheet extends ConsumerStatefulWidget {
  const _KeySheet({required this.service});

  final CatalogServiceDto service;

  @override
  ConsumerState<_KeySheet> createState() => _KeySheetState();
}

class _KeySheetState extends ConsumerState<_KeySheet> {
  final TextEditingController _key = TextEditingController();
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || _key.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    String? problem;
    try {
      final verdict = await ref
          .read(catalogKeyGatewayProvider)
          .save(widget.service, _key.text);
      if (verdict != KeyVerdictDto.accepted) {
        problem = verdictMessage(verdict, widget.service);
      }
    } on BridgeError catch (error) {
      problem = pesanError(error);
    }
    if (!mounted) return;
    refreshCatalogKeys(ref);
    if (problem == null) return Navigator.of(context).pop();
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = catalogKeyCopy(widget.service);
    final problem = _problem;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.lg,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Spacing.lg,
              children: [
                SheetText(copy.gives),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: CatalogKeySteps(steps: copy.steps),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: ShadInput(
                    controller: _key,
                    placeholder: Text('Tempel ${copy.keyName}'),
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    onSubmitted: (_) => _save(),
                  ),
                ),
                if (problem != null) SheetText(problem),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: Spacing.sm,
            children: [
              SmallButton(
                key: const Key('key-page'),
                label: 'Ambil kunci',
                onTap: () => ref.read(urlOpenerProvider).open(copy.page),
              ),
              SmallButton(
                key: const Key('key-save'),
                label: _busy ? 'Memeriksa…' : 'Simpan',
                strong: true,
                onTap: _busy ? null : _save,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
