import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/pesan_error.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../data/providers/gateway_providers.dart';
import '../../platform/url_opener.dart';
import '../../src/rust/dto/catalog_keys.dart';
import '../../src/rust/error.dart';
import 'catalog_key_labels.dart';
import 'catalog_key_steps.dart';
import 'settings_widgets.dart';

class CatalogKeyCard extends ConsumerStatefulWidget {
  const CatalogKeyCard({
    super.key,
    required this.service,
    required this.active,
    required this.onChanged,
    this.titled = true,
  });

  final CatalogServiceDto service;
  final bool active;
  final VoidCallback onChanged;
  final bool titled;

  @override
  ConsumerState<CatalogKeyCard> createState() => _CatalogKeyCardState();
}

class _CatalogKeyCardState extends ConsumerState<CatalogKeyCard> {
  final TextEditingController _key = TextEditingController();
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String message;
    try {
      message = await work();
    } on BridgeError catch (error) {
      message = pesanError(error);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
    });
    widget.onChanged();
  }

  Future<String> _save() async {
    final gateway = ref.read(catalogKeyGatewayProvider);
    final verdict = await gateway.save(widget.service, _key.text);
    if (verdict != KeyVerdictDto.rejected) _key.clear();
    return verdictMessage(verdict, widget.service);
  }

  Future<String> _remove() async {
    await ref.read(catalogKeyGatewayProvider).remove(widget.service);
    return 'Kunci dicabut. Aplikasi kembali memakai sumber bawaan.';
  }

  void _submit() {
    if (_key.text.trim().isNotEmpty) _run(_save);
  }

  @override
  Widget build(BuildContext context) {
    final copy = catalogKeyCopy(widget.service);
    final message = _message;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.titled) SettingsHeading(copy.title),
        SettingsNote(copy.gives),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.screenGutter,
            vertical: Spacing.sm,
          ),
          child: widget.active ? _activeRow() : _entry(copy),
        ),
        if (message != null) SettingsNote(message),
      ],
    );
  }

  Widget _activeRow() {
    return Row(
      children: [
        const Expanded(child: Text('Kunci tersimpan di HP ini')),
        ShadButton.outline(
          enabled: !_busy,
          onPressed: () => _run(_remove),
          child: const Text('Cabut kunci'),
        ),
      ],
    );
  }

  Widget _entry(CatalogKeyCopy copy) {
    return ValueListenableBuilder(
      valueListenable: _key,
      builder: (context, typed, _) {
        final ready = typed.text.trim().isNotEmpty;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Spacing.md,
          children: [
            CatalogKeySteps(steps: copy.steps),
            ShadButton.raw(
              variant: ready
                  ? ShadButtonVariant.outline
                  : ShadButtonVariant.primary,
              onPressed: () => ref.read(urlOpenerProvider).open(copy.page),
              child: const Text('Ambil kunci'),
            ),
            ShadInput(
              controller: _key,
              placeholder: Text('Tempel ${copy.keyName}'),
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (_) => _submit(),
            ),
            ShadButton.raw(
              variant: ready
                  ? ShadButtonVariant.primary
                  : ShadButtonVariant.outline,
              enabled: !_busy,
              onPressed: _submit,
              child: Text(_busy ? 'Memeriksa…' : 'Simpan kunci'),
            ),
          ],
        );
      },
    );
  }
}
