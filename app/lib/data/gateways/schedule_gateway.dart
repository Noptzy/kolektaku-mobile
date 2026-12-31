import '../../src/rust/api/schedule.dart' as api;
import '../../src/rust/dto/schedule.dart';

abstract interface class ScheduleGateway {
  Future<List<ScheduledTitleDto>> list(DateTime from, DateTime to);
}

class BridgeScheduleGateway implements ScheduleGateway {
  const BridgeScheduleGateway();

  @override
  Future<List<ScheduledTitleDto>> list(DateTime from, DateTime to) =>
      api.scheduleList(fromSecs: _seconds(from), toSecs: _seconds(to));

  int _seconds(DateTime moment) => moment.millisecondsSinceEpoch ~/ 1000;
}
