import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/keep_for.dart';
import '../../data/gateways/catalog_gateway.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import 'detail_request.dart';

typedef UnitsArgs = ({DetailRequest request, String? source});

Future<DetailViewDto?> _glance(
  CatalogGateway gateway,
  DetailRequest request,
) async {
  try {
    return await gateway.detailGlance(request.kind, request.reference);
  } on Object {
    return null;
  }
}

final detailProvider = StreamProvider.autoDispose
    .family<DetailViewDto, DetailRequest>((ref, request) async* {
      ref.keepFor(detailKeepAlive);
      final gateway = ref.watch(catalogGatewayProvider);
      DetailViewDto? stored;
      try {
        stored = await gateway.detailStored(request.kind, request.reference);
      } on Object {
        stored = null;
      }
      stored ??= await _glance(gateway, request);
      if (stored != null) yield stored;
      try {
        yield await gateway.detail(request.kind, request.reference);
      } on Object {
        if (stored == null) rethrow;
      }
    });

final seasonChainProvider = FutureProvider.autoDispose
    .family<List<MediaSummaryDto>, DetailRequest>((ref, request) async {
      final reference = request.reference;
      if (request.kind != MediaKindDto.anime ||
          reference.kind != MediaRefKind.catalog) {
        return const [];
      }
      ref.keepFor(detailKeepAlive);
      final gateway = ref.watch(catalogGatewayProvider);
      String? title;
      try {
        title = await ref.watch(
          detailProvider(request)
              .selectAsync((view) => view.catalog?.detail.summary.titleRomaji),
        );
      } on Object {
        title = null;
      }
      try {
        return await gateway.seasonChain(reference.id, title: title);
      } on Object {
        return const [];
      }
    });

final storedUnitsProvider = FutureProvider.autoDispose
    .family<UnitsDto?, UnitsArgs>((ref, args) async {
      try {
        final stored = await ref
            .watch(catalogGatewayProvider)
            .unitsStored(args.request.reference);
        final wanted = args.source;
        if (stored == null || (wanted != null && stored.source != wanted)) {
          return null;
        }
        return stored;
      } on Object {
        return null;
      }
    });

final unitsProvider = FutureProvider.autoDispose.family<UnitsDto, UnitsArgs>((
  ref,
  args,
) {
  ref.keepFor(detailKeepAlive);
  return ref
      .watch(catalogGatewayProvider)
      .units(args.request.reference, source: args.source);
});

final lastProgressProvider = FutureProvider.autoDispose
    .family<ProgressDto?, DetailRequest>(
      (ref, request) => ref
          .watch(libraryGatewayProvider)
          .lastProgress(request.kind, request.reference),
    );

final unitProgressProvider = FutureProvider.autoDispose
    .family<Map<double, ProgressDto>, DetailRequest>((ref, request) async {
      final history = await ref
          .watch(libraryGatewayProvider)
          .history(request.kind);
      return {
        for (final item in history)
          if (item.reference == request.reference) item.unitNumber: item,
      };
    });

final unitOrderProvider = FutureProvider.autoDispose
    .family<UnitOrderDto, DetailRequest>(
      (ref, request) => ref
          .watch(libraryGatewayProvider)
          .unitOrder(request.kind, request.reference),
    );
