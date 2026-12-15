import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

import '../../core/providers/database_provider.dart';
import '../../data/nps/nps_service.dart';
import '../../database/app_database.dart';

final npsServiceProvider =
    Provider<NpsService>((ref) => NpsService(ref.watch(databaseProvider)));

final npsSchemesProvider = StreamProvider<List<NpsScheme>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.npsSchemes)..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .watch();
});

final npsLotsProvider = StreamProvider.family<List<NpsLot>, int>((ref, id) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.npsLots)..where((t) => t.itemId.equals(id))).watch();
});

final npsAllocationProvider =
    StreamProvider.family<List<NpsAllocation>, int>((ref, id) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.npsAllocations)..where((t) => t.itemId.equals(id)))
      .watch();
});

/// Today's move of an NPS account (see [NpsService.dailyChange]); redone when
/// the NAVs are refreshed.
final npsDailyChangeProvider = FutureProvider.autoDispose
    .family<({int changePaise, int basePaise, DateTime date})?, int>((ref, id) {
  ref.watch(npsSchemesProvider);
  return ref.read(npsServiceProvider).dailyChange(id);
});

/// Where the last NAV refresh came from (see [NpsNavClient.lastSource]); null
/// before the first refresh.
final npsNavSourceProvider = FutureProvider.autoDispose<String?>((ref) {
  ref.watch(npsSchemesProvider);
  return ref.read(appSettingsDaoProvider).getSetting('nps_nav_source');
});
