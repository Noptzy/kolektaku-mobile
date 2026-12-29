import 'package:flutter/widgets.dart';

import 'local_watch_route.dart';
import 'title_watch.dart';
import 'watch_request.dart';

class WatchRoute extends StatefulWidget {
  const WatchRoute({super.key, required this.request});

  final WatchRequest request;

  @override
  State<WatchRoute> createState() => _WatchRouteState();
}

class _WatchRouteState extends State<WatchRoute> {
  late WatchRequest _request = widget.request;

  @override
  Widget build(BuildContext context) {
    if (_request.fromDownload) return LocalWatchRoute(request: _request);
    return TitleWatch(
      key: ValueKey(_request.reference),
      request: _request,
      onOpen: (request) => setState(() => _request = request),
    );
  }
}
