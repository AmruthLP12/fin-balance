import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../database/app_database.dart';
import '../../database/daos/accounts_dao.dart';
import '../../database/daos/app_settings_dao.dart';
import '../../database/daos/categories_dao.dart';
import '../../database/daos/financial_items_dao.dart';
import '../../database/daos/mutual_fund_dao.dart';
import '../../database/daos/profiles_dao.dart';
import '../../database/daos/recurring_transactions_dao.dart';
import '../../database/daos/sips_dao.dart';
import '../../database/daos/swps_dao.dart';
import '../../database/daos/transactions_dao.dart';
import '../../database/daos/valuations_dao.dart';

/// Global provider for the Drift AppDatabase singleton.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final profilesDaoProvider = Provider<ProfilesDao>((ref) {
  return ref.watch(databaseProvider).profilesDao;
});

final categoriesDaoProvider = Provider<CategoriesDao>((ref) {
  return ref.watch(databaseProvider).categoriesDao;
});

final accountsDaoProvider = Provider<AccountsDao>((ref) {
  return ref.watch(databaseProvider).accountsDao;
});

final financialItemsDaoProvider = Provider<FinancialItemsDao>((ref) {
  return ref.watch(databaseProvider).financialItemsDao;
});

final transactionsDaoProvider = Provider<TransactionsDao>((ref) {
  return ref.watch(databaseProvider).transactionsDao;
});

final valuationsDaoProvider = Provider<ValuationsDao>((ref) {
  return ref.watch(databaseProvider).valuationsDao;
});

final recurringTransactionsDaoProvider =
    Provider<RecurringTransactionsDao>((ref) {
  return ref.watch(databaseProvider).recurringTransactionsDao;
});

final appSettingsDaoProvider = Provider<AppSettingsDao>((ref) {
  return ref.watch(databaseProvider).appSettingsDao;
});

final mutualFundDaoProvider = Provider<MutualFundDao>((ref) {
  return ref.watch(databaseProvider).mutualFundDao;
});

final sipsDaoProvider = Provider<SipsDao>((ref) {
  return ref.watch(databaseProvider).sipsDao;
});

final swpsDaoProvider = Provider<SwpsDao>((ref) {
  return ref.watch(databaseProvider).swpsDao;
});

/// Category tab shown on the Liabilities screen ('loans' or 'other_liability').
final liabilitiesActiveCategoryProvider =
    StateProvider<String>((ref) => 'loans');

/// Show exact rupees instead of K / L / Cr shorthand (Overview toggle).
final fullAmountsProvider = StateProvider<bool>((ref) => false);

/// One item, live (also after it is closed).
final financialItemByIdProvider =
    StreamProvider.family<FinancialItem?, int>((ref, id) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.financialItems)..where((t) => t.id.equals(id)))
      .watchSingleOrNull();
});

/// Tracks whether the user has picked a profile during this session's startup flow.
/// Selected main tab (0 Overview, 1 Assets, 2 Liabilities, 3 Activity, 4 Settings).
final mainTabProvider = StateProvider<int>((ref) => 0);

/// One-shot request for the Assets tab to show a category (e.g. 'mutual_fund'); consumed by the screen.
/// Category tab currently shown on the Assets screen (drives the + button).
final assetsActiveCategoryProvider =
    StateProvider<String>((ref) => 'mutual_fund');

/// Sub-category chip selected inside the Assets tab (e.g. 'fixed_deposit').
final assetsSubCategoryProvider = StateProvider<String>((ref) => 'all');

final assetsCategoryRequestProvider = StateProvider<String?>((ref) => null);

final hasSelectedInitialProfileProvider = StateProvider<bool>((ref) => false);

/// StateNotifier to manage active profile selection and persistence.
class ActiveProfileNotifier extends StateNotifier<int> {
  final Ref _ref;
  bool _chosen = false;

  ActiveProfileNotifier(this._ref) : super(1) {
    _loadPersistedProfile();
  }

  Future<void> _loadPersistedProfile() async {
    final settingsDao = _ref.read(appSettingsDaoProvider);
    final profilesDao = _ref.read(profilesDaoProvider);
    final persisted =
        int.tryParse(await settingsDao.getSetting('active_profile_id') ?? '');
    final saved =
        persisted == null ? null : await profilesDao.getProfileById(persisted);
    final fallback = saved != null && !saved.isArchived
        ? null
        : await profilesDao.getDefaultProfile();
    // A profile picked while this was loading wins over the stored one.
    if (_chosen) return;
    if (fallback != null) {
      state = fallback.id;
    } else if (saved != null && !saved.isArchived) {
      state = saved.id;
    }
  }

  /// Switch the active financial profile and persist in AppSettings.
  Future<void> switchProfile(int newProfileId) async {
    _chosen = true;
    state = newProfileId;
    final settingsDao = _ref.read(appSettingsDaoProvider);
    await settingsDao.setSetting('active_profile_id', newProfileId.toString());
  }
}

/// Provider for the currently active profile ID.
final activeProfileIdProvider =
    StateNotifierProvider<ActiveProfileNotifier, int>((ref) {
  return ActiveProfileNotifier(ref);
});

/// Stream provider for all active non-archived profiles (for the profile switcher UI).
final allProfilesProvider = StreamProvider<List<FinancialProfile>>((ref) {
  return ref.watch(profilesDaoProvider).watchAllProfiles();
});

/// Stream provider for all profiles including archived ones (for Profile Management).
final allProfilesWithArchivedProvider =
    StreamProvider<List<FinancialProfile>>((ref) {
  return ref.watch(profilesDaoProvider).watchAllProfiles(includeArchived: true);
});

/// Stream provider for the currently selected active profile object.
final activeProfileProvider = StreamProvider<FinancialProfile?>((ref) {
  final activeId = ref.watch(activeProfileIdProvider);
  return ref.watch(profilesDaoProvider).watchProfileById(activeId);
});

/// Stream provider for the active profile's financial accounts.
final activeProfileAccountsProvider =
    StreamProvider<List<FinancialAccount>>((ref) {
  final activeId = ref.watch(activeProfileIdProvider);
  return ref.watch(accountsDaoProvider).watchAccountsByProfile(activeId);
});

/// Stream provider for the active profile's assets.
final activeProfileAssetsProvider = StreamProvider<List<FinancialItem>>((ref) {
  final activeId = ref.watch(activeProfileIdProvider);
  return ref.watch(financialItemsDaoProvider).watchAssetsByProfile(activeId);
});

/// The active profile's ongoing loans: active with an amount still owed.
/// Closed or fully repaid loans never count towards totals.
final activeProfileLiabilitiesProvider =
    StreamProvider<List<FinancialItem>>((ref) {
  final activeId = ref.watch(activeProfileIdProvider);
  return ref
      .watch(financialItemsDaoProvider)
      .watchLiabilitiesByProfile(activeId)
      .map((l) => l.where((i) => i.currentValuationPaise > 0).toList());
});

/// Every loan of the active profile, closed ones included (for the filter).
final activeProfileAllLiabilitiesProvider =
    StreamProvider<List<FinancialItem>>((ref) {
  final activeId = ref.watch(activeProfileIdProvider);
  return ref
      .watch(financialItemsDaoProvider)
      .watchItemsByProfile(activeId, itemType: 'liability', status: '');
});

/// Keeps only items of profiles shown in the family overview (not archived).
List<FinancialItem> visibleProfilesOnly(
    List<FinancialItem> items, List<FinancialProfile>? profiles) {
  if (profiles == null) return items;
  final ids = {for (final p in profiles) p.id};
  return items.where((i) => ids.contains(i.profileId)).toList();
}

/// Stream provider for all active assets across the household's visible profiles.
final householdAssetsProvider = StreamProvider<List<FinancialItem>>((ref) {
  final profiles = ref.watch(allProfilesProvider).value;
  return ref
      .watch(financialItemsDaoProvider)
      .watchHouseholdItems(itemType: 'asset')
      .map((l) => visibleProfilesOnly(l, profiles));
});

/// Ongoing loans (amount still owed) across the household's visible profiles.
final householdLiabilitiesProvider = StreamProvider<List<FinancialItem>>((ref) {
  final profiles = ref.watch(allProfilesProvider).value;
  return ref
      .watch(financialItemsDaoProvider)
      .watchHouseholdItems(itemType: 'liability')
      .map((l) => visibleProfilesOnly(l, profiles))
      .map((l) => l.where((i) => i.currentValuationPaise > 0).toList());
});

/// Stream provider for the active profile's recent transactions.
final activeProfileTransactionsProvider =
    StreamProvider<List<Transaction>>((ref) {
  final activeId = ref.watch(activeProfileIdProvider);
  return ref
      .watch(transactionsDaoProvider)
      .watchRecentTransactionsForProfile(activeId);
});

/// Every transaction of the active profile (the one above stops at 50 rows).
final allProfileTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final activeId = ref.watch(activeProfileIdProvider);
  return ref
      .watch(transactionsDaoProvider)
      .watchTransactionsFrom(activeId, DateTime(1970));
});

/// The active profile's transactions dated this calendar month.
final thisMonthTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final activeId = ref.watch(activeProfileIdProvider);
  final now = DateTime.now();
  return ref
      .watch(transactionsDaoProvider)
      .watchTransactionsFrom(activeId, DateTime(now.year, now.month, 1));
});

/// Stream provider for all transactions belonging to a specific item and profile.
final transactionsByItemProvider =
    StreamProvider.family<List<Transaction>, ({int profileId, int itemId})>(
        (ref, arg) {
  return ref
      .watch(transactionsDaoProvider)
      .watchTransactionsByItem(arg.profileId, arg.itemId);
});

/// Stream provider for schedules belonging to a specific financial item.
final schedulesByItemProvider = StreamProvider.family<
    List<RecurringTransaction>, ({int profileId, int itemId})>((ref, arg) {
  return ref
      .watch(recurringTransactionsDaoProvider)
      .watchSchedulesByItem(arg.profileId, arg.itemId);
});

/// Stream provider for all SIP plans belonging to the active profile.
final activeProfileSipPlansProvider = StreamProvider<List<SipPlan>>((ref) {
  final profileId = ref.watch(activeProfileIdProvider);
  return ref.watch(sipsDaoProvider).watchSipsByProfile(profileId);
});

/// Stream provider for SIP plans linked to a specific holding/financial item.
final sipsByHoldingProvider =
    StreamProvider.family<List<SipPlan>, int>((ref, holdingId) {
  return ref.watch(sipsDaoProvider).watchSipsByFinancialItem(holdingId);
});

/// Stream provider for periods of a given SIP plan.
final sipPeriodsProvider =
    StreamProvider.family<List<SipSchedulePeriod>, int>((ref, sipPlanId) {
  return ref.watch(sipsDaoProvider).watchSchedulePeriods(sipPlanId);
});

/// Stream provider for installments of a given SIP plan.
final sipInstallmentsProvider =
    StreamProvider.family<List<SipInstallment>, int>((ref, sipPlanId) {
  return ref.watch(sipsDaoProvider).watchInstallments(sipPlanId);
});

/// Stream provider for SWP plans linked to a specific holding/financial item.
final swpsByHoldingProvider =
    StreamProvider.family<List<SwpPlan>, int>((ref, holdingId) {
  return ref.watch(swpsDaoProvider).watchSwpsByHolding(holdingId);
});

/// Stream provider for periods of a given SWP plan.
final swpPeriodsProvider =
    StreamProvider.family<List<SwpSchedulePeriod>, int>((ref, swpPlanId) {
  return ref.watch(swpsDaoProvider).watchSchedulePeriods(swpPlanId);
});

/// Stream provider for installments of a given SWP plan.
final swpInstallmentsProvider =
    StreamProvider.family<List<SwpInstallment>, int>((ref, swpPlanId) {
  return ref.watch(swpsDaoProvider).watchInstallments(swpPlanId);
});

/// Stream provider for all active financial categories.
final allCategoriesProvider = StreamProvider<List<FinancialCategory>>((ref) {
  return ref.watch(categoriesDaoProvider).watchAllCategories();
});

/// Stream provider for categories filtered by profile and classification.
final categoriesForProfileProvider = StreamProvider.family<
    List<FinancialCategory>,
    ({int? profileId, String? classification})>((ref, arg) {
  return ref.watch(categoriesDaoProvider).watchCategoriesForProfile(
      arg.profileId,
      classification: arg.classification);
});
