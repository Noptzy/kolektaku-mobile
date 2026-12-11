import 'package:kolektaku/platform/background_checks.dart';

class FakeScheduler implements ChecksScheduler {
  final List<(int, bool)> scheduled = [];
  int cancels = 0;

  @override
  Future<void> schedule(int hours, {required bool cellular}) async =>
      scheduled.add((hours, cellular));

  @override
  Future<void> cancel() async => cancels++;
}
