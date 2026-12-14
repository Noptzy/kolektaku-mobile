import 'package:flutter/widgets.dart';

import '../../widgets/state_view.dart';

class OfflineSearchNote extends StatelessWidget {
  const OfflineSearchNote({super.key});

  @override
  Widget build(BuildContext context) {
    return const StateView.offline(
      key: Key('offline-search'),
      title: 'Cari butuh internet',
      message:
          'Saat offline, hanya unduhan yang bisa dibuka. Lihat di Beranda '
          '› Tontonan offline.',
      actionLabel: null,
    );
  }
}
