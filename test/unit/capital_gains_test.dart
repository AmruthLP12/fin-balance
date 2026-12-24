import 'package:finbalance/core/calculations/capital_gains.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

Transaction tx(int id, String type, DateTime date, int units, int amount,
        {int charges = 0}) =>
    Transaction(
      id: id,
      profileId: 1,
      transactionType: type,
      categoryId: 1,
      transactionDate: date,
      amountPaise: amount,
      chargesPaise: charges,
      unitsMicroUnits: units * 1000000,
      source: 'manual',
      createdAt: date,
      updatedAt: date,
    );

void main() {
  final now = DateTime(2026, 12, 24);

  test('units held more than 365 days are long term, the rest short term', () {
    final g = computeCapitalGains([
      tx(1, 'investment_purchase', DateTime(2025, 12, 1), 10, 10000), // 388 d
      tx(2, 'investment_purchase', DateTime(2025, 12, 24), 10, 12000), // 365 d
    ], currentValuePaise: 30000, asOf: now);
    expect(g.longUnits, 10 * 1000000);
    expect(g.shortUnits, 10 * 1000000); // exactly 365 days is still short
    expect(g.longUnrealisedPaise, 15000 - 10000);
    expect(g.shortUnrealisedPaise, 15000 - 12000);
  });

  test(
      'a sale uses the oldest units first and splits by how long they were held',
      () {
    final g = computeCapitalGains([
      tx(1, 'investment_purchase', DateTime(2024, 1, 1), 10, 10000),
      tx(2, 'investment_purchase', DateTime(2026, 6, 1), 10, 20000),
      // sells 15: 10 old (long) + 5 recent (short); proceeds 30000
      tx(3, 'redemption', DateTime(2026, 9, 1), 15, 30000),
    ], currentValuePaise: 6000, asOf: now);
    // long: 20000 of the proceeds for 10000 cost; short: 10000 for 10000
    expect(g.longRealisedPaise, 10000);
    expect(g.shortRealisedPaise, 0);
    expect(g.soldUnits, 15 * 1000000);
    expect(g.soldCostPaise, 20000);
    expect(g.soldProceedsPaise, 30000);
    expect(g.shortUnits, 5 * 1000000);
    expect(g.longUnits, 0);
    expect(g.shortUnrealisedPaise, 6000 - 10000);
  });

  test('charges add to the cost of a buy and come off a sale', () {
    final g = computeCapitalGains([
      tx(1, 'investment_purchase', DateTime(2026, 11, 1), 1, 1000, charges: 10),
      tx(2, 'redemption', DateTime(2026, 12, 1), 1, 1200, charges: 20),
    ], currentValuePaise: 0, asOf: now);
    expect(g.shortRealisedPaise, 1180 - 1010);
  });

  test('nothing held or sold gives zeros', () {
    final g = computeCapitalGains([], currentValuePaise: 0, asOf: now);
    expect(g.unrealisedPaise, 0);
    expect(g.realisedPaise, 0);
  });
}
