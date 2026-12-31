import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../src/rust/dto/media.dart';
import '../detail/detail_request.dart';
import 'film_profile.dart';
import 'profile_request.dart';

void openProfile(BuildContext context, ProfileRequest request) =>
    context.push(Routes.profile, extra: request);

void openWork(
  BuildContext context,
  ProfileRequest from,
  MediaSummaryDto media,
) => from.maker == null
    ? context.push(Routes.detail, extra: DetailRequest.catalog(media))
    : context.push(Routes.film, extra: filmOfWork(media.id));
