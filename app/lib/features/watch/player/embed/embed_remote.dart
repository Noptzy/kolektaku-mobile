import 'package:flutter/foundation.dart';

import 'embed_link.dart';

mixin EmbedRemote {
  @protected
  EmbedLink? get pageLink;

  Future<void> play() async => pageLink?.play();

  Future<void> pause() async => pageLink?.pause();

  Future<void> selectQuality(String? id) async => pageLink?.quality(id);
}
