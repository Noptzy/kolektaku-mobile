import 'package:flutter_riverpod/flutter_riverpod.dart';

class NewsTestSignal extends Notifier<int> {
  @override
  int build() => 0;

  void ring() => state++;
}

final newsTestSignalProvider = NotifierProvider<NewsTestSignal, int>(
  NewsTestSignal.new,
);
