import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../src/rust/dto/schedule.dart';
import 'gateway_providers.dart';

const _daysAhead = 7;

typedef ScheduleSpan = ({DateTime from, DateTime to});

ScheduleSpan scheduleSpan(DateTime now) => (
  from: DateTime(now.year, now.month, now.day - 1),
  to: DateTime(now.year, now.month, now.day + _daysAhead + 1),
);

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final scheduleSpanProvider = Provider.autoDispose<ScheduleSpan>(
  (ref) => scheduleSpan(ref.watch(clockProvider)()),
);

final scheduleProvider = FutureProvider.autoDispose<List<ScheduledTitleDto>>((
  ref,
) {
  final span = ref.watch(scheduleSpanProvider);
  return ref.watch(scheduleGatewayProvider).list(span.from, span.to);
});
