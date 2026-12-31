import 'package:kolektaku/data/gateways/schedule_gateway.dart';
import 'package:kolektaku/src/rust/dto/schedule.dart';

class FakeScheduleGateway implements ScheduleGateway {
  List<ScheduledTitleDto> titles = [];
  Object? failure;
  final List<(DateTime, DateTime)> asked = [];

  @override
  Future<List<ScheduledTitleDto>> list(DateTime from, DateTime to) async {
    asked.add((from, to));
    if (failure case final failure?) throw failure;
    return titles;
  }
}
