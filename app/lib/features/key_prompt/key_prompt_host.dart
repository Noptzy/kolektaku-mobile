import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../src/rust/dto/catalog_keys.dart';
import '../settings/catalog_keys_provider.dart';
import 'key_prompt_dialog.dart';
import 'key_prompt_providers.dart';

class KeyPromptHost extends ConsumerStatefulWidget {
  const KeyPromptHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<KeyPromptHost> createState() => _KeyPromptHostState();
}

class _KeyPromptHostState extends ConsumerState<KeyPromptHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _offer());
  }

  Future<List<CatalogServiceDto>> _wanted() async {
    try {
      if (await ref.read(keyPromptStoreProvider).seen()) return const [];
      return missingKeys(await ref.read(catalogKeysProvider.future));
    } on Object {
      return const [];
    }
  }

  Future<void> _offer() async {
    if (!mounted) return;
    final services = await _wanted();
    if (services.isEmpty || !mounted) return;
    await ref.read(keyPromptStoreProvider).markSeen();
    if (!mounted) return;
    await showShadDialog<void>(
      context: context,
      builder: (_) => KeyPromptDialog(services: services),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
