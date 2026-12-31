import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

bool cameFrom(BuildContext context, String place) {
  final matches = GoRouter.of(context)
      .routerDelegate
      .currentConfiguration
      .matches;
  return matches.length > 1 &&
      matches[matches.length - 2].matchedLocation == place;
}

void leaveToDetail(BuildContext context, String place, Object request) {
  if (cameFrom(context, place)) {
    context.pop();
  } else {
    context.pushReplacement(place, extra: request);
  }
}
