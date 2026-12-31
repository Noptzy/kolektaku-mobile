import 'package:flutter/widgets.dart';

import 'playback_engine.dart';

class EngineView extends StatelessWidget {
  EngineView({required this.engine}) : super(key: GlobalObjectKey(engine));

  final PlaybackEngine engine;

  @override
  Widget build(BuildContext context) => engine.view;
}
