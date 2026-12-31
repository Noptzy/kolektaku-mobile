import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../src/rust/dto/media.dart';
import '../../src/rust/error.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/state_view.dart';
import 'detail_body.dart';
import 'detail_busy.dart';
import 'detail_providers.dart';
import 'detail_request.dart';
import 'detail_skeleton.dart';
import 'known_title.dart';
import 'page/phone_title_tools.dart';
import 'page/title_state.dart';

class DetailScreen extends ConsumerWidget {
  const DetailScreen({super.key, required this.request});

  final DetailRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void retry() => ref.invalidate(detailProvider(request));
    return ToolsAnchor(
      child: KnownTitle(
        request: request,
        builder: (request, opened) => Consumer(
          builder: (context, ref, page) => ToolsBusy(
            busy: ref.watch(detailBusyProvider(request)),
            child: page!,
          ),
          child: opened.when(
            loading: () =>
                DetailSkeleton(isBook: request.kind != MediaKindDto.anime),
            error: (error, stack) => TitleState(
              child: error is BridgeError
                  ? ErrorStateView(error: error, onRetry: retry)
                  : StateView.error(
                      title: 'Ada yang tidak beres',
                      message: 'Detail belum bisa dimuat.',
                      actionLabel: 'Coba lagi',
                      onAction: retry,
                    ),
            ),
            data: (view) => DetailBody(
              key: ValueKey(request.reference),
              request: request,
              view: view,
            ),
          ),
        ),
      ),
    );
  }
}
