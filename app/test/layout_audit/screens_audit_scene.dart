import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../features/detail/detail_support.dart';

const long =
    'Tensei shitara Slime Datta Ken Gaiden: Tempest no Kyoudai to Sekai no '
    'Hate de Hajimaru Mono Gatari yang Judulnya Sangat Panjang Sekali';

DetailRequest request(MediaKindDto kind) =>
    DetailRequest(kind: kind, reference: ref(filmId));
