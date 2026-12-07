import 'package:drift/drift.dart';

/// Cached NPS scheme list with the latest NAV (NAV = rupees x 1,000,000).
class NpsSchemes extends Table {
  TextColumn get code => text()();
  TextColumn get name => text()();
  IntColumn get navMicro => integer().nullable()();
  DateTimeColumn get navDate => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {code};
}

/// The split a person uses for NEW contributions into an NPS account
/// (percentages total 100, stored in hundredths: 33.5% = 3350). Old
/// contributions keep the split they were made with.
class NpsAllocations extends Table {
  IntColumn get itemId => integer().customConstraint(
      'NOT NULL REFERENCES financial_items(id) ON DELETE CASCADE')();
  TextColumn get schemeCode => text()();
  IntColumn get percent => integer()();

  @override
  Set<Column> get primaryKey => {itemId, schemeCode};
}

/// One scheme's share of one contribution: money, NAV used and units bought.
/// Units are x 1,000,000.
class NpsLots extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer().customConstraint(
      'NOT NULL REFERENCES financial_items(id) ON DELETE CASCADE')();
  IntColumn get transactionId => integer()();
  TextColumn get schemeCode => text()();
  IntColumn get amountPaise => integer()();
  IntColumn get navMicro => integer()();
  IntColumn get unitsMicro => integer()();
}
