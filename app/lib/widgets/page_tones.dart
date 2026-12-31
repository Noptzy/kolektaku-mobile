import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/kolektaku_theme.dart';
import '../data/providers/title_hue_provider.dart';
import 'wide_frame.dart';

class PageTones extends ConsumerStatefulWidget {
  const PageTones({super.key, required this.coverUrl, required this.child});

  final String? coverUrl;
  final Widget child;

  @override
  ConsumerState<PageTones> createState() => _PageTonesState();
}

class _PageTonesState extends ConsumerState<PageTones> {
  void _tell(double? hue) {
    final control = FrameScope.of(context);
    if (control == null || control.hue.value == hue) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) control.hue.value = hue;
    });
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.coverUrl;
    final hue = url == null ? null : ref.watch(titleHueProvider(url)).value;
    _tell(hue);
    return TitleTones(hue: hue, child: widget.child);
  }
}
