import 'package:flutter/widgets.dart';

import '../../src/rust/error.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/state_view.dart';

const _stateHeight = 420.0;

class _Framed extends StatelessWidget {
  const _Framed({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: _stateHeight + inset,
      child: Padding(
        padding: EdgeInsets.only(top: inset),
        child: child,
      ),
    );
  }
}

class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _Framed(
      child: StateView.empty(
        title: 'Beranda masih kosong',
        message: 'Belum ada judul yang bisa ditampilkan. Coba lagi sebentar.',
        actionLabel: 'Coba lagi',
        onAction: onRetry,
      ),
    );
  }
}

class HomeFailureState extends StatelessWidget {
  const HomeFailureState({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    if (error is BridgeError) {
      return _Framed(
        child: ErrorStateView(error: error, onRetry: onRetry),
      );
    }
    return _Framed(
      child: StateView.error(
        title: 'Ada yang tidak beres',
        message: 'Beranda belum bisa dimuat.',
        actionLabel: 'Coba lagi',
        onAction: onRetry,
      ),
    );
  }
}
