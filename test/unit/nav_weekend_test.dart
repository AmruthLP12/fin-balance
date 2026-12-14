import 'package:drift/native.dart';
import 'package:finbalance/data/nav/nav_sync_service.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('weekend and Monday expect Friday\'s NAV', () {
    DateTime on(int d) =>
        NavSyncService.expectedNavDate(DateTime(2026, 12, d, 9));
    expect(on(11), DateTime(2026, 12, 10)); // Fri -> Thu
    expect(on(12), DateTime(2026, 12, 11)); // Sat -> Fri
    expect(on(13), DateTime(2026, 12, 11)); // Sun -> Fri
    expect(on(14), DateTime(2026, 12, 11)); // Mon -> Fri
    expect(on(15), DateTime(2026, 12, 14)); // Tue -> Mon
  });

  test(
      'a scheme holding Thursday\'s NAV is behind on Saturday, not once it has Friday\'s',
      () {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = NavSyncService(
        mutualFundDao: db.mutualFundDao,
        financialItemsDao: db.financialItemsDao,
        providers: const []);
    MutualFundScheme scheme(DateTime navDate, DateTime synced) =>
        MutualFundScheme(
            schemeCode: 1,
            schemeName: 'x',
            isFavorite: false,
            latestNavDate: navDate,
            lastSyncedAt: synced,
            createdAt: synced,
            updatedAt: synced);
    final sat = DateTime(2026, 12, 12, 10);
    final earlier = DateTime(2026, 12, 12, 3);
    expect(svc.navBehind(scheme(DateTime(2026, 12, 10), earlier), sat), isTrue);
    expect(
        svc.navBehind(scheme(DateTime(2026, 12, 11), earlier), sat), isFalse);
    // just tried: wait before asking again
    expect(
        svc.navBehind(
            scheme(DateTime(2026, 12, 10), DateTime(2026, 12, 12, 9)), sat),
        isFalse);
  });
}
