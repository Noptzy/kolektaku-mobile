import 'package:flutter/widgets.dart';

import '../../src/rust/error.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/state_view.dart';

const _height = 360.0;

class SearchNote extends StatelessWidget {
  const SearchNote._(this.view);

  const SearchNote.hint()
    : this._(
        const StateView.empty(
          title: 'Mau cari apa?',
          message: 'Ketik judul untuk mulai mencari.',
        ),
      );

  SearchNote.empty({required bool typed, required bool inAll})
    : this._(
        StateView.empty(
          title: 'Tidak ketemu',
          message: !typed
              ? 'Tidak ada yang cocok dengan filter ini. '
                    'Coba longgarkan filternya.'
              : inAll
              ? 'Coba judul lain, atau ejaan aslinya.'
              : 'Coba judul lain, atau cari di semua jenis.',
        ),
      );

  SearchNote.failed({required Object? error, required VoidCallback onRetry})
    : this._(
        error is BridgeError
            ? ErrorStateView(error: error, onRetry: onRetry)
            : StateView.error(
                title: 'Ada yang tidak beres',
                message: 'Pencarian belum bisa dijalankan.',
                actionLabel: 'Coba lagi',
                onAction: onRetry,
              ),
      );

  final Widget view;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: SizedBox(height: _height, child: view),
  );
}
