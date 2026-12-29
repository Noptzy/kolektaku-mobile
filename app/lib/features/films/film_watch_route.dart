import 'package:flutter/widgets.dart';

import '../watch/watch_request.dart';
import 'film_watch.dart';

export 'film_watch.dart' show filmEngineProvider;

class FilmWatchRoute extends StatefulWidget {
  const FilmWatchRoute({super.key, required this.request});

  final WatchRequest request;

  @override
  State<FilmWatchRoute> createState() => _FilmWatchRouteState();
}

class _FilmWatchRouteState extends State<FilmWatchRoute> {
  late WatchRequest _request = widget.request;

  @override
  Widget build(BuildContext context) => FilmWatch(
    key: ValueKey(_request.film),
    request: _request,
    onOpen: (request) => setState(() => _request = request),
  );
}
