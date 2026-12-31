import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/keep_for.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/profile.dart';
import 'film_profile.dart';
import 'profile_request.dart';

final profileProvider = FutureProvider.autoDispose
    .family<ProfileDto, ProfileRequest>((ref, request) async {
      ref.keepFor(detailKeepAlive);
      if (request.maker case final maker?) {
        final films = ref.watch(filmGatewayProvider);
        return profileOfFilmMaker(await films.maker(maker, request.id));
      }
      return ref
          .watch(catalogGatewayProvider)
          .profile(request.kind, request.id);
    });
