import 'dart:math' as math;

import 'package:drift/drift.dart';
import '../../core/scheduling/investment_schedule_service.dart';
import '../../core/scheduling/recurring_date_calculator.dart';
import '../app_database.dart';
import '../precision/financial_precision.dart';
import '../tables/financial_items.dart';
import '../tables/mutual_fund_schemes.dart';
import '../tables/sip_installments.dart';
import '../tables/sip_plans.dart';
import '../tables/sip_schedule_periods.dart';
import '../tables/transactions.dart';

part 'sips_dao.g.dart';

@DriftAccessor(tables: [
  SipPlans,
  SipSchedulePeriods,
  SipInstallments,
  MutualFundSchemes,
  FinancialItems,
  Transactions,
])
class SipsDao extends DatabaseAccessor<AppDatabase> with _$SipsDaoMixin {
  SipsDao(super.db);

  /// Applies invested/unit deltas to a linked holding (floored at 0) and revalues it
  /// at the scheme's latest NAV. With no known NAV the valuation falls back to cost
  /// basis; a NAV is never invented.
  Future<void> _applyToHolding(
    int holdingId,
    int schemeCode, {
    int deltaInvested = 0,
    int deltaUnits = 0,
  }) async {
    final holding = await db.financialItemsDao.getItemById(holdingId);
    if (holding == null) return;

    final newInvested = math.max(0, holding.initialValuePaise + deltaInvested);
    final newUnits = math.max(0, holding.unitCountMicroUnits + deltaUnits);
    final nav = (await db.mutualFundDao.getSchemeByCode(schemeCode))
            ?.latestNavMicroPaise ??
        0;

    await db.financialItemsDao.updateItem(
      holding.copyWith(
        initialValuePaise: newInvested,
        unitCountMicroUnits: newUnits,
        currentValuationPaise: nav > 0
            ? FinancialPrecision.calculateValuationPaise(
                unitCountMicroUnits: newUnits,
                navMicroPaise: nav,
              )
            : newInvested,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  /// Watch all active SIP plans for a profile.
  Stream<List<SipPlan>> watchSipsByProfile(int profileId) {
    return (select(sipPlans)
          ..where((tbl) => tbl.profileId.equals(profileId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  /// Watch SIP plans linked to a specific holding/financial item.
  Stream<List<SipPlan>> watchSipsByFinancialItem(int financialItemId) {
    return (select(sipPlans)
          ..where((tbl) => tbl.financialItemId.equals(financialItemId))
          ..orderBy([(t) => OrderingTerm.desc(t.startDate)]))
        .watch();
  }

  /// Get SIP plan by ID.
  Future<SipPlan?> getSipById(int id) {
    return (select(sipPlans)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  /// Watch single SIP plan by ID.
  Stream<SipPlan?> watchSipById(int id) {
    return (select(sipPlans)..where((tbl) => tbl.id.equals(id)))
        .watchSingleOrNull();
  }

  /// Watch all schedule periods for a SIP plan ordered chronologically.
  Stream<List<SipSchedulePeriod>> watchSchedulePeriods(int sipPlanId) {
    return (select(sipSchedulePeriods)
          ..where((tbl) => tbl.sipPlanId.equals(sipPlanId))
          ..orderBy([(t) => OrderingTerm.asc(t.effectiveFrom)]))
        .watch();
  }

  /// Get all schedule periods for a SIP plan.
  Future<List<SipSchedulePeriod>> getSchedulePeriods(int sipPlanId) {
    return (select(sipSchedulePeriods)
          ..where((tbl) => tbl.sipPlanId.equals(sipPlanId))
          ..orderBy([(t) => OrderingTerm.asc(t.effectiveFrom)]))
        .get();
  }

  /// Watch all installments for a SIP plan.
  Stream<List<SipInstallment>> watchInstallments(int sipPlanId) {
    return (select(sipInstallments)
          ..where((tbl) => tbl.sipPlanId.equals(sipPlanId))
          ..orderBy([(t) => OrderingTerm.asc(t.scheduledDate)]))
        .watch();
  }

  /// Get installments for a SIP plan.
  Future<List<SipInstallment>> getInstallments(int sipPlanId) {
    return (select(sipInstallments)
          ..where((tbl) => tbl.sipPlanId.equals(sipPlanId))
          ..orderBy([(t) => OrderingTerm.asc(t.scheduledDate)]))
        .get();
  }

  /// Create a new SIP plan with its initial schedule period and auto-generate installments.
  Future<int> createSipWithPeriod({
    required int profileId,
    required int schemeCode,
    required String name,
    required DateTime startDate,
    DateTime? endDate,
    required int amountPaise,
    required int deductionDay,
    String frequency = 'monthly',
    int? installmentCount,
    String? notes,
    int? financialItemId,
    bool generateInstallments = true,
    bool isSimulated = true,
  }) async {
    return transaction(() async {
      // 1. Create Master SIP Plan
      final sipId = await into(sipPlans).insert(
        SipPlansCompanion(
          profileId: Value(profileId),
          schemeCode: Value(schemeCode),
          name: Value(name),
          startDate: Value(startDate),
          endDate: endDate != null ? Value(endDate) : const Value.absent(),
          financialItemId: financialItemId != null
              ? Value(financialItemId)
              : const Value.absent(),
          notes: notes != null ? Value(notes) : const Value.absent(),
        ),
      );

      // 2. Create Initial Schedule Period
      final periodId = await into(sipSchedulePeriods).insert(
        SipSchedulePeriodsCompanion(
          sipPlanId: Value(sipId),
          effectiveFrom: Value(startDate),
          effectiveTo: endDate != null ? Value(endDate) : const Value.absent(),
          amountPaise: Value(amountPaise),
          deductionDay: Value(deductionDay),
          frequency: Value(frequency),
          notes: notes != null ? Value(notes) : const Value.absent(),
        ),
      );

      // 3. Generate Installments if requested
      if (generateInstallments) {
        final freq = ScheduleFrequency.fromString(frequency);
        final firstDate = (deductionDay != startDate.day &&
                freq == ScheduleFrequency.monthly)
            ? ((startDate.day <= deductionDay)
                ? DateTime.utc(startDate.year, startDate.month, deductionDay)
                : DateTime.utc(
                    startDate.year, startDate.month + 1, deductionDay))
            : startDate;
        final dates = InvestmentScheduleService.generateScheduleDatesRange(
          startDate: firstDate,
          endDate: endDate,
          installmentCount: installmentCount,
          frequency: freq,
          weekendToMonday: true,
        );

        for (final date in dates) {
          await into(sipInstallments).insert(
            SipInstallmentsCompanion(
              sipPlanId: Value(sipId),
              schedulePeriodId: Value(periodId),
              profileId: Value(profileId),
              scheduledDate: Value(date),
              expectedAmountPaise: Value(amountPaise),
              status: const Value('upcoming'),
              isSimulated: Value(isSimulated),
            ),
            onConflict: DoNothing(
              target: [
                sipInstallments.sipPlanId,
                sipInstallments.scheduledDate
              ],
            ),
          );
        }
      }

      return sipId;
    });
  }

  /// Add a new schedule period when an amount or deduction date changes (e.g. ₹100 -> ₹500, or 3rd -> 5th).
  /// Closes the previous period, preserves past installments, and schedules future installments.
  Future<int> addSchedulePeriod({
    required int sipPlanId,
    required DateTime effectiveFrom,
    DateTime? effectiveTo,
    required int amountPaise,
    required int deductionDay,
    String frequency = 'monthly',
    int? installmentCount,
    String? notes,
    bool generateFutureInstallments = true,
  }) async {
    return transaction(() async {
      final sip = await getSipById(sipPlanId);
      if (sip == null) throw ArgumentError('SIP $sipPlanId does not exist.');

      // 1. Close every period that is still open (not only the latest), so two
      // periods are never "ongoing" at once.
      final closingDate = effectiveFrom.subtract(const Duration(days: 1));
      await (update(sipSchedulePeriods)
            ..where((tbl) =>
                tbl.sipPlanId.equals(sipPlanId) & tbl.status.equals('active')))
          .write(
        SipSchedulePeriodsCompanion(
          effectiveTo: Value(closingDate),
          status: const Value('superseded'),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      // A new open period makes a stopped plan run again.
      await (update(sipPlans)..where((tbl) => tbl.id.equals(sipPlanId))).write(
        SipPlansCompanion(
          status: const Value('active'),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

      // 2. Create the new schedule period
      final newPeriodId = await into(sipSchedulePeriods).insert(
        SipSchedulePeriodsCompanion(
          sipPlanId: Value(sipPlanId),
          effectiveFrom: Value(effectiveFrom),
          effectiveTo:
              effectiveTo != null ? Value(effectiveTo) : const Value.absent(),
          amountPaise: Value(amountPaise),
          deductionDay: Value(deductionDay),
          frequency: Value(frequency),
          notes: notes != null ? Value(notes) : const Value.absent(),
        ),
      );

      // 3. Remove unconfirmed future installments on or after effectiveFrom to prevent overlaps
      await (delete(sipInstallments)
            ..where((tbl) =>
                tbl.sipPlanId.equals(sipPlanId) &
                tbl.scheduledDate.isBiggerOrEqualValue(effectiveFrom) &
                tbl.status.equals('upcoming') &
                tbl.isSimulated.equals(true)))
          .go();

      // 4. Generate new future installments
      if (generateFutureInstallments) {
        final freq = ScheduleFrequency.fromString(frequency);
        final firstDate = (deductionDay != effectiveFrom.day &&
                freq == ScheduleFrequency.monthly)
            ? ((effectiveFrom.day <= deductionDay)
                ? DateTime.utc(
                    effectiveFrom.year, effectiveFrom.month, deductionDay)
                : DateTime.utc(
                    effectiveFrom.year, effectiveFrom.month + 1, deductionDay))
            : effectiveFrom;
        final dates = InvestmentScheduleService.generateScheduleDatesRange(
          startDate: firstDate,
          endDate: effectiveTo,
          installmentCount: installmentCount,
          frequency: freq,
          weekendToMonday: true,
        );

        for (final date in dates) {
          await into(sipInstallments).insert(
            SipInstallmentsCompanion(
              sipPlanId: Value(sipPlanId),
              schedulePeriodId: Value(newPeriodId),
              profileId: Value(sip.profileId),
              scheduledDate: Value(date),
              expectedAmountPaise: Value(amountPaise),
              status: const Value('upcoming'),
              isSimulated: const Value(true),
            ),
            onConflict: DoNothing(
              target: [
                sipInstallments.sipPlanId,
                sipInstallments.scheduledDate
              ],
            ),
          );
        }
      }

      return newPeriodId;
    });
  }

  /// Records every installment of [sipPlanId] that is already due (its date is
  /// today or earlier) at the NAV on that date, as a SIP transaction on the
  /// holding. A schedule that starts in the past (say 2 Dec when today is 10 Dec)
  /// therefore takes 2 Dec at once instead of leaving it hanging. An installment
  /// with no NAV on or before its date is left upcoming. Returns how many were recorded.
  Future<int> recordDueInstallments(int sipPlanId) async {
    final sip = await getSipById(sipPlanId);
    final itemId = sip?.financialItemId;
    if (sip == null || itemId == null) return 0;
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final due = await (select(sipInstallments)
          ..where((t) =>
              t.sipPlanId.equals(sipPlanId) &
              t.status.equals('upcoming') &
              t.scheduledDate.isSmallerOrEqualValue(today))
          ..orderBy([(t) => OrderingTerm.asc(t.scheduledDate)]))
        .get();
    final categoryId = await db.categoriesDao.mutualFundCategoryId();
    var recorded = 0;
    // Transactions already linked to an installment of this plan.
    final linked = {
      for (final i in await (select(sipInstallments)
            ..where((t) => t.sipPlanId.equals(sipPlanId)))
          .get())
        if (i.transactionId != null) i.transactionId!
    };
    for (final inst in due) {
      // Already bought (CAS import or typed by hand) near this date for about
      // this amount? Link it instead of buying twice.
      final nearby = await (select(transactions)
            ..where((t) =>
                t.financialItemId.equals(itemId) &
                t.transactionType
                    .isIn(['investment_purchase', 'sip_investment']) &
                t.transactionDate.isBetweenValues(
                    inst.scheduledDate.subtract(const Duration(days: 5)),
                    inst.scheduledDate.add(const Duration(days: 5)))))
          .get();
      final existing = nearby
          .where((t) =>
              !linked.contains(t.id) &&
              (t.amountPaise + t.chargesPaise - inst.expectedAmountPaise)
                      .abs() <=
                  200)
          .firstOrNull;
      if (existing != null) {
        linked.add(existing.id);
        await linkTransactionToInstallment(
          sipPlanId: sipPlanId,
          transactionId: existing.id,
          transactionDate: inst.scheduledDate,
          amountPaise: existing.amountPaise,
          navMicroPaise: existing.unitPriceMicroPaise,
          unitsMicroUnits: existing.unitsMicroUnits,
          tolerance: Duration.zero,
        );
        continue;
      }
      final nav = await db.mutualFundDao
          .getNavOnOrBefore(sip.schemeCode, inst.scheduledDate);
      if (nav == null || nav.navMicroPaise <= 0) continue;
      final units = FinancialPrecision.calculateUnitsPurchased(
          amountPaise: inst.expectedAmountPaise,
          navMicroPaise: nav.navMicroPaise);
      await transaction(() async {
        final txId = await db.transactionsDao.recordInvestmentTransaction(
          profileId: inst.profileId,
          financialItemId: itemId,
          categoryId: categoryId,
          transactionType: 'sip_investment',
          transactionDate: inst.scheduledDate,
          amountPaise: inst.expectedAmountPaise,
          unitsMicroUnits: units,
          unitPriceMicroPaise: nav.navMicroPaise,
          sipPlanId: sipPlanId,
          source: 'sip_installment',
        );
        await linkTransactionToInstallment(
          sipPlanId: sipPlanId,
          transactionId: txId,
          transactionDate: inst.scheduledDate,
          amountPaise: inst.expectedAmountPaise,
          navMicroPaise: nav.navMicroPaise,
          unitsMicroUnits: units,
          tolerance: Duration.zero,
        );
      });
      recorded++;
    }
    return recorded;
  }

  /// Records the due installments of every SIP plan (see [recordDueInstallments]).
  /// [prepare] runs once per scheme first, e.g. to download its NAV history.
  Future<int> recordAllDueInstallments(
      {Future<void> Function(int schemeCode)? prepare}) async {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final due = await (select(sipInstallments)
          ..where((t) =>
              t.status.equals('upcoming') &
              t.scheduledDate.isSmallerOrEqualValue(today)))
        .get();
    final planIds = {for (final i in due) i.sipPlanId};
    var total = 0;
    final prepared = <int>{};
    for (final id in planIds) {
      final sip = await getSipById(id);
      if (sip == null) continue;
      if (prepare != null && prepared.add(sip.schemeCode)) {
        try {
          await prepare(sip.schemeCode);
        } catch (_) {}
      }
      total += await recordDueInstallments(id);
    }
    return total;
  }

  /// Close the active schedule period for a SIP plan, cancelling remaining future simulated installments.
  Future<void> closeSchedulePeriod({
    required int sipPlanId,
    DateTime? closeDate,
  }) async {
    return transaction(() async {
      final now = closeDate ?? DateTime.now().toUtc();
      final activePeriods = await (select(sipSchedulePeriods)
            ..where((tbl) =>
                tbl.sipPlanId.equals(sipPlanId) & tbl.status.equals('active')))
          .get();

      for (final period in activePeriods) {
        await (update(sipSchedulePeriods)
              ..where((tbl) => tbl.id.equals(period.id)))
            .write(
          SipSchedulePeriodsCompanion(
            effectiveTo: Value(now),
            status: const Value('closed'),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
      }

      await (update(sipPlans)..where((tbl) => tbl.id.equals(sipPlanId))).write(
        SipPlansCompanion(
          status: const Value('stopped'),
          endDate: Value(now),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

      // Cancel future simulated installments
      await (update(sipInstallments)
            ..where((tbl) =>
                tbl.sipPlanId.equals(sipPlanId) &
                tbl.scheduledDate.isBiggerOrEqualValue(now) &
                tbl.status.equals('upcoming') &
                tbl.isSimulated.equals(true)))
          .write(
        const SipInstallmentsCompanion(
          status: Value('cancelled'),
        ),
      );
    });
  }

  /// Bulk historical SIP entry: records a continuous historical period (e.g. Jan 2024 to Apr 2024 at ₹100),
  /// generating all individual historical installments automatically.
  Future<int> recordBulkHistoricalSip({
    required int profileId,
    required int schemeCode,
    required String name,
    required DateTime fromDate,
    required DateTime toDate,
    required int amountPaise,
    required int deductionDay,
    required bool markAsConfirmed,
    int? purchaseNavMicroPaise,
    String? notes,
    int? financialItemId,
  }) async {
    return transaction(() async {
      // 1. Create Master SIP
      final sipId = await into(sipPlans).insert(
        SipPlansCompanion(
          profileId: Value(profileId),
          schemeCode: Value(schemeCode),
          name: Value(name),
          startDate: Value(fromDate),
          endDate: Value(toDate),
          financialItemId: financialItemId != null
              ? Value(financialItemId)
              : const Value.absent(),
          notes: notes != null ? Value(notes) : const Value.absent(),
          status: const Value('completed'),
        ),
      );

      // 2. Create Period
      final periodId = await into(sipSchedulePeriods).insert(
        SipSchedulePeriodsCompanion(
          sipPlanId: Value(sipId),
          effectiveFrom: Value(fromDate),
          effectiveTo: Value(toDate),
          amountPaise: Value(amountPaise),
          deductionDay: Value(deductionDay),
          status: const Value('completed'),
          notes: notes != null ? Value(notes) : const Value.absent(),
        ),
      );

      // 3. Generate occurrences
      final dates = RecurringDateCalculator.generateMonthlyOccurrences(
        fromDate: fromDate,
        toDate: toDate,
        configuredDay: deductionDay,
      );

      for (final date in dates) {
        int? unitsMicro;
        if (purchaseNavMicroPaise != null && purchaseNavMicroPaise > 0) {
          unitsMicro = FinancialPrecision.calculateUnitsPurchased(
            amountPaise: amountPaise,
            navMicroPaise: purchaseNavMicroPaise,
          );
        }

        int? txId;
        if (markAsConfirmed) {
          // Find or default category
          final categoryId = await db.categoriesDao.mutualFundCategoryId();

          txId = await into(transactions).insert(
            TransactionsCompanion(
              profileId: Value(profileId),
              transactionType: const Value('investment_purchase'),
              categoryId: Value(categoryId),
              financialItemId: financialItemId != null
                  ? Value(financialItemId)
                  : const Value.absent(),
              transactionDate: Value(date),
              amountPaise: Value(amountPaise),
              unitsMicroUnits:
                  unitsMicro != null ? Value(unitsMicro) : const Value.absent(),
              unitPriceMicroPaise: purchaseNavMicroPaise != null
                  ? Value(purchaseNavMicroPaise)
                  : const Value.absent(),
              source: const Value('simulated_sip'),
              notes: Value('Historical SIP installment for $name'),
            ),
          );
        }

        await into(sipInstallments).insert(
          SipInstallmentsCompanion(
            sipPlanId: Value(sipId),
            schedulePeriodId: Value(periodId),
            profileId: Value(profileId),
            scheduledDate: Value(date),
            expectedAmountPaise: Value(amountPaise),
            status: Value(markAsConfirmed ? 'recorded' : 'simulated'),
            isSimulated: Value(!markAsConfirmed),
            actualInvestmentDate:
                markAsConfirmed ? Value(date) : const Value.absent(),
            actualAmountPaise:
                markAsConfirmed ? Value(amountPaise) : const Value.absent(),
            purchaseNavMicroPaise: purchaseNavMicroPaise != null
                ? Value(purchaseNavMicroPaise)
                : const Value.absent(),
            unitsMicroUnits:
                unitsMicro != null ? Value(unitsMicro) : const Value.absent(),
            transactionId: txId != null ? Value(txId) : const Value.absent(),
          ),
          onConflict: DoNothing(
            target: [sipInstallments.sipPlanId, sipInstallments.scheduledDate],
          ),
        );
      }

      return sipId;
    });
  }

  /// Record an actual manual investment for a due installment.
  Future<bool> recordActualInstallment({
    required int installmentId,
    required DateTime actualDate,
    required int actualAmountPaise,
    int? purchaseNavMicroPaise,
    int? unitsMicroUnits,
    String? notes,
  }) async {
    return transaction(() async {
      final installment = await (select(sipInstallments)
            ..where((tbl) => tbl.id.equals(installmentId)))
          .getSingleOrNull();

      if (installment == null) return false;

      final sip = await getSipById(installment.sipPlanId);
      if (sip == null) return false;

      // Calculate units if purchaseNav provided and units not passed
      int? calculatedUnits = unitsMicroUnits;
      if (calculatedUnits == null &&
          purchaseNavMicroPaise != null &&
          purchaseNavMicroPaise > 0) {
        calculatedUnits = FinancialPrecision.calculateUnitsPurchased(
          amountPaise: actualAmountPaise,
          navMicroPaise: purchaseNavMicroPaise,
        );
      }

      // Record transaction
      final categoryId = await db.categoriesDao.mutualFundCategoryId();

      final txId = await into(transactions).insert(
        TransactionsCompanion(
          profileId: Value(installment.profileId),
          transactionType: const Value('investment_purchase'),
          categoryId: Value(categoryId),
          financialItemId: sip.financialItemId != null
              ? Value(sip.financialItemId!)
              : const Value.absent(),
          transactionDate: Value(actualDate),
          amountPaise: Value(actualAmountPaise),
          unitsMicroUnits: calculatedUnits != null
              ? Value(calculatedUnits)
              : const Value.absent(),
          unitPriceMicroPaise: purchaseNavMicroPaise != null
              ? Value(purchaseNavMicroPaise)
              : const Value.absent(),
          source: const Value('manual'),
          notes: Value(notes ?? 'SIP installment for ${sip.name}'),
        ),
      );

      // Update installment
      await (update(sipInstallments)
            ..where((tbl) => tbl.id.equals(installmentId)))
          .write(
        SipInstallmentsCompanion(
          status: const Value('recorded'),
          isSimulated: const Value(false),
          actualInvestmentDate: Value(actualDate),
          actualAmountPaise: Value(actualAmountPaise),
          purchaseNavMicroPaise: purchaseNavMicroPaise != null
              ? Value(purchaseNavMicroPaise)
              : const Value.absent(),
          unitsMicroUnits: calculatedUnits != null
              ? Value(calculatedUnits)
              : const Value.absent(),
          transactionId: Value(txId),
          notes: notes != null ? Value(notes) : const Value.absent(),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

      if (sip.financialItemId != null) {
        await _applyToHolding(
          sip.financialItemId!,
          sip.schemeCode,
          deltaInvested: actualAmountPaise,
          deltaUnits: calculatedUnits ?? 0,
        );
      }

      return true;
    });
  }

  /// Marks the planned installment closest to [transactionDate] as recorded by an
  /// already-saved transaction, so a SIP investment entered through the transaction
  /// form no longer leaves its installment showing as upcoming.
  ///
  /// Only `upcoming` installments within [tolerance] are considered. The holding is
  /// not touched: the transaction DAO has already applied the units and amount.
  /// Returns false when nothing matched.
  Future<bool> linkTransactionToInstallment({
    required int sipPlanId,
    required int transactionId,
    required DateTime transactionDate,
    required int amountPaise,
    int? navMicroPaise,
    int? unitsMicroUnits,
    Duration tolerance = const Duration(days: 31),
  }) async {
    final candidates = await (select(sipInstallments)
          ..where((tbl) =>
              tbl.sipPlanId.equals(sipPlanId) & tbl.status.equals('upcoming')))
        .get();

    SipInstallment? best;
    var bestGap = tolerance + const Duration(days: 1);
    for (final c in candidates) {
      final gap = c.scheduledDate.difference(transactionDate).abs();
      if (gap <= tolerance && gap < bestGap) {
        best = c;
        bestGap = gap;
      }
    }
    if (best == null) return false;

    await (update(sipInstallments)..where((tbl) => tbl.id.equals(best!.id)))
        .write(
      SipInstallmentsCompanion(
        status: const Value('recorded'),
        isSimulated: const Value(false),
        actualInvestmentDate: Value(transactionDate),
        actualAmountPaise: Value(amountPaise),
        purchaseNavMicroPaise: Value(navMicroPaise),
        unitsMicroUnits: Value(unitsMicroUnits),
        transactionId: Value(transactionId),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
    return true;
  }

  /// Mark an installment as skipped.
  Future<int> skipInstallment(int installmentId) {
    return (update(sipInstallments)
          ..where((tbl) => tbl.id.equals(installmentId)))
        .write(
      SipInstallmentsCompanion(
        status: const Value('skipped'),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<int> unmarkInstallment(int installmentId) {
    return (update(sipInstallments)
          ..where((tbl) => tbl.id.equals(installmentId)))
        .write(
      SipInstallmentsCompanion(
        status: const Value('upcoming'),
        transactionId: const Value(null),
        actualInvestmentDate: const Value(null),
        actualAmountPaise: const Value(null),
        purchaseNavMicroPaise: const Value(null),
        unitsMicroUnits: const Value(null),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<bool> updateLinkedTransaction({
    required int transactionId,
    required DateTime date,
    required int amountPaise,
    int? purchaseNavMicroPaise,
    int? unitsMicroUnits,
    String? notes,
  }) async {
    return transaction(() async {
      final installment = await (select(sipInstallments)
            ..where((tbl) => tbl.transactionId.equals(transactionId)))
          .getSingleOrNull();
      final transaction =
          await db.transactionsDao.getTransactionById(transactionId);
      if (transaction == null) return false;

      final oldAmount = transaction.amountPaise;
      final oldUnits = transaction.unitsMicroUnits ?? 0;
      await db.transactionsDao.updateTransaction(
        transaction.copyWith(
          transactionDate: date,
          amountPaise: amountPaise,
          netAmountPaise: Value(amountPaise),
          unitsMicroUnits: Value(unitsMicroUnits),
          unitPriceMicroPaise: Value(purchaseNavMicroPaise),
          notes: Value(notes?.trim().isEmpty == true ? null : notes?.trim()),
          updatedAt: DateTime.now().toUtc(),
        ),
      );

      if (installment != null) {
        await (update(sipInstallments)
              ..where((tbl) => tbl.id.equals(installment.id)))
            .write(
          SipInstallmentsCompanion(
            actualInvestmentDate: Value(date),
            actualAmountPaise: Value(amountPaise),
            purchaseNavMicroPaise: Value(purchaseNavMicroPaise),
            unitsMicroUnits: Value(unitsMicroUnits),
            notes: Value(notes?.trim().isEmpty == true ? null : notes?.trim()),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
      }

      if (transaction.financialItemId != null) {
        await _applyToHolding(
          transaction.financialItemId!,
          transaction.sipPlanId != null
              ? (await getSipById(transaction.sipPlanId!))?.schemeCode ?? 0
              : 0,
          deltaInvested: amountPaise - oldAmount,
          deltaUnits: (unitsMicroUnits ?? 0) - oldUnits,
        );
      }
      return true;
    });
  }

  /// Changes the date and amount of an installment that has not been recorded.
  /// A Saturday or Sunday date moves to the following Monday.
  Future<int> updatePlannedInstallment({
    required int installmentId,
    required DateTime date,
    required int amountPaise,
  }) {
    final d = InvestmentScheduleService.nextWeekday(
        DateTime.utc(date.year, date.month, date.day));
    return (update(sipInstallments)
          ..where((t) =>
              t.id.equals(installmentId) & t.status.isNotValue('recorded')))
        .write(SipInstallmentsCompanion(
      scheduledDate: Value(d),
      expectedAmountPaise: Value(amountPaise),
      updatedAt: Value(DateTime.now().toUtc()),
    ));
  }

  Future<int> pauseSip(int sipPlanId) {
    return (update(sipPlans)..where((tbl) => tbl.id.equals(sipPlanId))).write(
      SipPlansCompanion(
        status: const Value('paused'),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<int> resumeSip(int sipPlanId) {
    return (update(sipPlans)..where((tbl) => tbl.id.equals(sipPlanId))).write(
      SipPlansCompanion(
        status: const Value('active'),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  /// Mark an installment as cancelled.
  Future<int> cancelInstallment(int installmentId) {
    return (update(sipInstallments)
          ..where((tbl) => tbl.id.equals(installmentId)))
        .write(
      SipInstallmentsCompanion(
        status: const Value('cancelled'),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  /// Atomically delete an individual installment, removing its linked transaction and updating the holding.
  Future<bool> deleteInstallment(int installmentId) async {
    return transaction(() async {
      final inst = await (select(sipInstallments)
            ..where((tbl) => tbl.id.equals(installmentId)))
          .getSingleOrNull();
      if (inst == null) return false;

      // 1. Remove linked transaction if present
      if (inst.transactionId != null) {
        await (delete(transactions)
              ..where((tbl) => tbl.id.equals(inst.transactionId!)))
            .go();
      }

      // 2. Adjust holding if units or amount were contributed
      final unitsToRemove = inst.unitsMicroUnits ?? 0;
      final amountToRemove = inst.actualAmountPaise ?? 0;
      if (unitsToRemove > 0 || amountToRemove > 0) {
        final sip = await getSipById(inst.sipPlanId);
        if (sip != null && sip.financialItemId != null) {
          await _applyToHolding(
            sip.financialItemId!,
            sip.schemeCode,
            deltaInvested: -amountToRemove,
            deltaUnits: -unitsToRemove,
          );
        }
      }

      // 3. Delete installment record
      await (delete(sipInstallments)
            ..where((tbl) => tbl.id.equals(installmentId)))
          .go();
      return true;
    });
  }

  /// Cancel all future/upcoming installments for a SIP plan, preserving historical recorded investments.
  Future<int> cancelFutureInstallments(int sipPlanId) async {
    return transaction(() async {
      final count = await (update(sipInstallments)
            ..where((tbl) =>
                tbl.sipPlanId.equals(sipPlanId) &
                (tbl.status.equals('upcoming') |
                    tbl.status.equals('simulated'))))
          .write(
        SipInstallmentsCompanion(
          status: const Value('cancelled'),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

      await (update(sipPlans)..where((tbl) => tbl.id.equals(sipPlanId))).write(
        SipPlansCompanion(
          status: const Value('stopped'),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

      return count;
    });
  }

  /// Atomically delete a SIP Plan and all associated periods, installments, and exclusively linked transactions.
  ///
  /// Cascade rules:
  /// 1. Finds all installments belonging to this SIP plan.
  /// 2. Gathers all transaction IDs linked to these installments.
  /// 3. Computes the confirmed units and amount generated by this SIP's installments.
  /// 4. Deletes exclusively linked transactions from `Transactions`.
  /// 5. Deletes all installments belonging to this SIP plan.
  /// 6. Deletes all schedule periods belonging to this SIP plan.
  /// 7. Deletes the master SIP plan.
  /// 8. Cleans up or recalculates the associated holding (`FinancialItem`):
  ///    - If no other SIPs and no other transactions exist for the holding, deletes the holding.
  ///    - Otherwise, decrements the units and invested capital and recalculates valuation.
  /// 9. Guarantees that shared market reference data (`MutualFundSchemes`, `NavHistory`) is NEVER deleted.
  /// 10. Executes all operations atomically within a Drift database transaction.
  Future<bool> deleteSip(int sipPlanId) async {
    return transaction(() async {
      final sip = await getSipById(sipPlanId);
      if (sip == null) return false;

      // 1. Fetch all installments for this SIP plan
      final installments = await (select(sipInstallments)
            ..where((tbl) => tbl.sipPlanId.equals(sipPlanId)))
          .get();

      // 2. Identify all exclusively linked transaction IDs
      final txIds = installments
          .map((i) => i.transactionId)
          .whereType<int>()
          .toSet()
          .toList();

      int unitsToRemove = 0;
      int investedToRemove = 0;
      for (final inst in installments) {
        if (inst.unitsMicroUnits != null && inst.unitsMicroUnits! > 0) {
          unitsToRemove += inst.unitsMicroUnits!;
        }
        if (inst.actualAmountPaise != null && inst.actualAmountPaise! > 0) {
          investedToRemove += inst.actualAmountPaise!;
        }
      }

      // 3. Delete transactions
      if (txIds.isNotEmpty) {
        await (delete(transactions)..where((tbl) => tbl.id.isIn(txIds))).go();
      }

      // 4. Delete installments
      await (delete(sipInstallments)
            ..where((tbl) => tbl.sipPlanId.equals(sipPlanId)))
          .go();

      // 5. Delete schedule periods
      await (delete(sipSchedulePeriods)
            ..where((tbl) => tbl.sipPlanId.equals(sipPlanId)))
          .go();

      // 6. Delete master SIP plan
      await (delete(sipPlans)..where((tbl) => tbl.id.equals(sipPlanId))).go();

      // 7. Inspect linked holding
      if (sip.financialItemId != null) {
        final holdingId = sip.financialItemId!;
        final otherSips = await (select(sipPlans)
              ..where((tbl) =>
                  tbl.financialItemId.equals(holdingId) &
                  tbl.id.isNotValue(sipPlanId)))
            .get();

        final remainingTxs = await (select(transactions)
              ..where((tbl) => tbl.financialItemId.equals(holdingId)))
            .get();

        if (otherSips.isEmpty && remainingTxs.isEmpty) {
          // No remaining SIPs or transactions for this holding -> delete holding
          await (delete(financialItems)
                ..where((tbl) => tbl.id.equals(holdingId)))
              .go();
        } else {
          await _applyToHolding(
            holdingId,
            sip.schemeCode,
            deltaInvested: -investedToRemove,
            deltaUnits: -unitsToRemove,
          );
        }
      }

      return true;
    });
  }

  /// Create a complete investment schedule for a mutual fund asset.
  ///
  /// Guarantees:
  /// 1. Links to or creates an isolated profile holding (`FinancialItem`).
  /// 2. Calculates historical NAV applicable for EACH past scheduled installment.
  /// 3. Marks past installments as `pending_valuation` if historical NAV is missing without inventing NAV.
  /// 4. Leaves future installments as planned contributions without calculating future units using today's NAV.
  /// 5. Separates confirmed user investments from future planned amounts.
  Future<InvestmentScheduleResult> createInvestmentSchedule({
    required int profileId,
    required int schemeCode,
    required String schemeName,
    String? fundHouse,
    required int amountPerInstallmentPaise,
    required DateTime startDate,
    int? installmentCount,
    int? totalInstallments,
    required ScheduleFrequency frequency,
    String? name,
    String? notes,
    bool markPastAsConfirmed = true,
    int? latestNavMicroPaise,
    DateTime? asOfDate,
  }) async {
    final effectiveCount = installmentCount ?? totalInstallments ?? 1;
    return transaction(() async {
      // 1. Ensure master scheme exists in mutual_fund_schemes
      await db.mutualFundDao.upsertScheme(
        MutualFundSchemesCompanion(
          schemeCode: Value(schemeCode),
          schemeName: Value(schemeName),
          fundHouse:
              fundHouse != null ? Value(fundHouse) : const Value.absent(),
          latestNavMicroPaise: latestNavMicroPaise != null
              ? Value(latestNavMicroPaise)
              : const Value.absent(),
        ),
      );

      // 2. Calculate schedule dates and past/future partition
      final schedule = InvestmentScheduleService.calculateSchedule(
        startDate: startDate,
        installmentCount: effectiveCount,
        frequency: frequency,
        weekendToMonday: true,
        amountPerInstallmentPaise: amountPerInstallmentPaise,
        asOfDate: asOfDate,
      );

      // 3. Find existing holding or create a new profile-owned holding
      final existingHolding = await (select(financialItems)
            ..where((tbl) =>
                tbl.profileId.equals(profileId) &
                tbl.subType.equals('mutual_fund') &
                tbl.externalCode.equals(schemeCode.toString()) &
                tbl.status.equals('active')))
          .getSingleOrNull();

      final categoryId = await db.categoriesDao.mutualFundCategoryId();

      int holdingId;
      if (existingHolding == null) {
        holdingId = await into(financialItems).insert(
          FinancialItemsCompanion(
            profileId: Value(profileId),
            name: Value(schemeName),
            itemType: const Value('asset'),
            subType: const Value('mutual_fund'),
            categoryId: Value(categoryId),
            externalCode: Value(schemeCode.toString()),
            initialValuePaise: const Value(0),
            currentValuationPaise: const Value(0),
            unitCountMicroUnits: const Value(0),
            status: const Value('active'),
          ),
        );
      } else {
        holdingId = existingHolding.id;
      }

      // 4. Create Master SipPlan
      final isAllPast = schedule.futureInstallments == 0;
      final sipId = await into(sipPlans).insert(
        SipPlansCompanion(
          profileId: Value(profileId),
          financialItemId: Value(holdingId),
          schemeCode: Value(schemeCode),
          name: Value(name ?? '$schemeName (${frequency.label})'),
          startDate: Value(startDate),
          endDate: schedule.occurrences.isNotEmpty
              ? Value(schedule.occurrences.last.scheduledDate)
              : Value(startDate),
          status: Value(isAllPast ? 'completed' : 'active'),
          notes: notes != null ? Value(notes) : const Value.absent(),
        ),
      );

      // 5. Create Initial Schedule Period
      final periodId = await into(sipSchedulePeriods).insert(
        SipSchedulePeriodsCompanion(
          sipPlanId: Value(sipId),
          effectiveFrom: Value(startDate),
          effectiveTo: schedule.occurrences.isNotEmpty
              ? Value(schedule.occurrences.last.scheduledDate)
              : Value(startDate),
          amountPaise: Value(amountPerInstallmentPaise),
          deductionDay: Value(startDate.day),
          frequency: Value(frequency.name),
          status: const Value('active'),
          notes: notes != null ? Value(notes) : const Value.absent(),
        ),
      );

      // 6. Generate individual occurrences
      int confirmedInvestedPaise = 0;
      int confirmedUnitsMicro = 0;
      int valuedPastCount = 0;
      int pendingValuationCount = 0;

      for (final occ in schedule.occurrences) {
        if (occ.isPast) {
          // Look up historical NAV on or before this scheduled date
          final navRecord = await db.mutualFundDao.getNavOnOrBefore(
            schemeCode,
            occ.scheduledDate,
          );

          if (navRecord != null && navRecord.navMicroPaise > 0) {
            final purchaseNav = navRecord.navMicroPaise;
            final units = FinancialPrecision.calculateUnitsPurchased(
              amountPaise: amountPerInstallmentPaise,
              navMicroPaise: purchaseNav,
            );
            valuedPastCount++;

            int? txId;
            if (markPastAsConfirmed) {
              confirmedInvestedPaise += amountPerInstallmentPaise;
              confirmedUnitsMicro += units;

              txId = await into(transactions).insert(
                TransactionsCompanion(
                  profileId: Value(profileId),
                  transactionType: const Value('investment_purchase'),
                  categoryId: Value(categoryId),
                  financialItemId: Value(holdingId),
                  transactionDate: Value(occ.scheduledDate),
                  amountPaise: Value(amountPerInstallmentPaise),
                  unitsMicroUnits: Value(units),
                  unitPriceMicroPaise: Value(purchaseNav),
                  source: const Value('sip_installment'),
                  notes: Value(
                    'SIP installment for $schemeName (NAV: ₹${FinancialPrecision.microPaiseToNav(purchaseNav).toStringAsFixed(4)} as of ${navRecord.navDate.toIso8601String().split('T').first})',
                  ),
                ),
              );
            }

            await into(sipInstallments).insert(
              SipInstallmentsCompanion(
                sipPlanId: Value(sipId),
                schedulePeriodId: Value(periodId),
                profileId: Value(profileId),
                scheduledDate: Value(occ.scheduledDate),
                expectedAmountPaise: Value(amountPerInstallmentPaise),
                status: Value(markPastAsConfirmed ? 'recorded' : 'simulated'),
                isSimulated: Value(!markPastAsConfirmed),
                actualInvestmentDate: Value(occ.scheduledDate),
                actualAmountPaise: Value(amountPerInstallmentPaise),
                purchaseNavMicroPaise: Value(purchaseNav),
                unitsMicroUnits: Value(units),
                transactionId:
                    txId != null ? Value(txId) : const Value.absent(),
                notes: Value(
                  'Applicable NAV date: ${navRecord.navDate.toIso8601String().split('T').first}',
                ),
              ),
              onConflict: DoNothing(
                target: [
                  sipInstallments.sipPlanId,
                  sipInstallments.scheduledDate,
                ],
              ),
            );
          } else {
            // Missing NAV -> pending_valuation
            pendingValuationCount++;
            await into(sipInstallments).insert(
              SipInstallmentsCompanion(
                sipPlanId: Value(sipId),
                schedulePeriodId: Value(periodId),
                profileId: Value(profileId),
                scheduledDate: Value(occ.scheduledDate),
                expectedAmountPaise: Value(amountPerInstallmentPaise),
                status: const Value('pending_valuation'),
                isSimulated: Value(!markPastAsConfirmed),
                actualInvestmentDate: markPastAsConfirmed
                    ? Value(occ.scheduledDate)
                    : const Value.absent(),
                actualAmountPaise: markPastAsConfirmed
                    ? Value(amountPerInstallmentPaise)
                    : const Value.absent(),
                notes: const Value('Historical NAV pending for this date'),
              ),
              onConflict: DoNothing(
                target: [
                  sipInstallments.sipPlanId,
                  sipInstallments.scheduledDate,
                ],
              ),
            );
          }
        } else {
          // Future installment -> planned occurrence, NO units calculated using today's NAV
          await into(sipInstallments).insert(
            SipInstallmentsCompanion(
              sipPlanId: Value(sipId),
              schedulePeriodId: Value(periodId),
              profileId: Value(profileId),
              scheduledDate: Value(occ.scheduledDate),
              expectedAmountPaise: Value(amountPerInstallmentPaise),
              status: const Value('upcoming'),
              isSimulated: const Value(true),
            ),
            onConflict: DoNothing(
              target: [
                sipInstallments.sipPlanId,
                sipInstallments.scheduledDate,
              ],
            ),
          );
        }
      }

      // 7. Update holding totals with confirmed past investments
      if (confirmedInvestedPaise > 0 || confirmedUnitsMicro > 0) {
        await _applyToHolding(
          holdingId,
          schemeCode,
          deltaInvested: confirmedInvestedPaise,
          deltaUnits: confirmedUnitsMicro,
        );
      }

      return InvestmentScheduleResult(
        sipPlanId: sipId,
        financialItemId: holdingId,
        totalInstallments: schedule.totalInstallments,
        pastInstallments: schedule.pastInstallments,
        futureInstallments: schedule.futureInstallments,
        valuedPastInstallments: valuedPastCount,
        pendingValuationInstallments: pendingValuationCount,
        confirmedInvestedPaise: confirmedInvestedPaise,
        futurePlannedPaise: schedule.futureScheduledAmountPaise,
        totalUnitsMicroUnits: confirmedUnitsMicro,
      );
    });
  }

  /// Retries valuation for all installments marked `pending_valuation` under a scheme.
  Future<int> revaluePendingInstallments(int schemeCode) async {
    return transaction(() async {
      // Find all pending valuation installments for this scheme
      final pendingQuery = select(sipInstallments).join([
        innerJoin(
          sipPlans,
          sipPlans.id.equalsExp(sipInstallments.sipPlanId),
        ),
      ])
        ..where(sipPlans.schemeCode.equals(schemeCode) &
            sipInstallments.status.equals('pending_valuation'));

      final rows = await pendingQuery.get();
      if (rows.isEmpty) return 0;

      int revaluedCount = 0;
      final categoryId = await db.categoriesDao.mutualFundCategoryId();

      for (final row in rows) {
        final inst = row.readTable(sipInstallments);
        final sip = row.readTable(sipPlans);

        final navRecord = await db.mutualFundDao.getNavOnOrBefore(
          schemeCode,
          inst.scheduledDate,
        );

        if (navRecord != null && navRecord.navMicroPaise > 0) {
          final purchaseNav = navRecord.navMicroPaise;
          final units = FinancialPrecision.calculateUnitsPurchased(
            amountPaise: inst.expectedAmountPaise,
            navMicroPaise: purchaseNav,
          );

          int? txId = inst.transactionId;
          // If this was a confirmed investment, create transaction
          if (!inst.isSimulated && txId == null) {
            txId = await into(transactions).insert(
              TransactionsCompanion(
                profileId: Value(inst.profileId),
                transactionType: const Value('investment_purchase'),
                categoryId: Value(categoryId),
                financialItemId: sip.financialItemId != null
                    ? Value(sip.financialItemId!)
                    : const Value.absent(),
                transactionDate: Value(inst.scheduledDate),
                amountPaise: Value(inst.expectedAmountPaise),
                unitsMicroUnits: Value(units),
                unitPriceMicroPaise: Value(purchaseNav),
                source: const Value('sip_installment'),
                notes: Value('Revalued SIP installment for ${sip.name}'),
              ),
            );

            // Update holding
            if (sip.financialItemId != null) {
              await _applyToHolding(
                sip.financialItemId!,
                schemeCode,
                deltaInvested: inst.expectedAmountPaise,
                deltaUnits: units,
              );
            }
          }

          // Update installment record
          await (update(sipInstallments)
                ..where((tbl) => tbl.id.equals(inst.id)))
              .write(
            SipInstallmentsCompanion(
              status: Value(inst.isSimulated ? 'simulated' : 'recorded'),
              actualInvestmentDate: Value(inst.scheduledDate),
              actualAmountPaise: Value(inst.expectedAmountPaise),
              purchaseNavMicroPaise: Value(purchaseNav),
              unitsMicroUnits: Value(units),
              transactionId: txId != null ? Value(txId) : const Value.absent(),
              notes: Value(
                'Valued from NAV on ${navRecord.navDate.toIso8601String().split('T').first}',
              ),
              updatedAt: Value(DateTime.now().toUtc()),
            ),
          );

          revaluedCount++;
        }
      }

      return revaluedCount;
    });
  }

  /// Update an investment schedule's future occurrences while preserving all historical transactions.
  Future<bool> updateInvestmentSchedule({
    required int sipPlanId,
    required DateTime effectiveDate,
    required int newAmountPaise,
    required ScheduleFrequency newFrequency,
    required int remainingInstallments,
    String? notes,
  }) async {
    return transaction(() async {
      final sip = await getSipById(sipPlanId);
      if (sip == null) return false;

      final normalizedEffective = DateTime.utc(
        effectiveDate.year,
        effectiveDate.month,
        effectiveDate.day,
      );

      // 1. Delete only future upcoming unrecorded occurrences on or after effectiveDate
      await (delete(sipInstallments)
            ..where((tbl) =>
                tbl.sipPlanId.equals(sipPlanId) &
                tbl.scheduledDate.isBiggerOrEqualValue(normalizedEffective) &
                (tbl.status.equals('upcoming') | tbl.isSimulated.equals(true))))
          .go();

      // 2. Archive active period by setting effectiveTo
      final activePeriods = await (select(sipSchedulePeriods)
            ..where((tbl) =>
                tbl.sipPlanId.equals(sipPlanId) & tbl.status.equals('active')))
          .get();

      for (final period in activePeriods) {
        await (update(sipSchedulePeriods)
              ..where((tbl) => tbl.id.equals(period.id)))
            .write(
          SipSchedulePeriodsCompanion(
            effectiveTo: Value(
              normalizedEffective.subtract(const Duration(days: 1)),
            ),
            status: const Value('superseded'),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
      }

      // 3. Generate future dates starting from effectiveDate
      final futureDates = InvestmentScheduleService.generateScheduleDates(
        startDate: normalizedEffective,
        installmentCount: remainingInstallments,
        frequency: newFrequency,
        weekendToMonday: true,
      );

      final newEndDate =
          futureDates.isNotEmpty ? futureDates.last : normalizedEffective;

      // 4. Create new schedule period
      final periodId = await into(sipSchedulePeriods).insert(
        SipSchedulePeriodsCompanion(
          sipPlanId: Value(sipPlanId),
          effectiveFrom: Value(normalizedEffective),
          effectiveTo: Value(newEndDate),
          amountPaise: Value(newAmountPaise),
          deductionDay: Value(normalizedEffective.day),
          frequency: Value(newFrequency.name),
          status: const Value('active'),
          notes: notes != null ? Value(notes) : const Value.absent(),
        ),
      );

      // 5. Insert new future installments
      for (final date in futureDates) {
        await into(sipInstallments).insert(
          SipInstallmentsCompanion(
            sipPlanId: Value(sipPlanId),
            schedulePeriodId: Value(periodId),
            profileId: Value(sip.profileId),
            scheduledDate: Value(date),
            expectedAmountPaise: Value(newAmountPaise),
            status: const Value('upcoming'),
            isSimulated: const Value(true),
          ),
          onConflict: DoNothing(
            target: [
              sipInstallments.sipPlanId,
              sipInstallments.scheduledDate,
            ],
          ),
        );
      }

      // 6. Update master SIP plan end date and status
      await (update(sipPlans)..where((tbl) => tbl.id.equals(sipPlanId))).write(
        SipPlansCompanion(
          endDate: Value(newEndDate),
          status: const Value('active'),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

      return true;
    });
  }
}

/// Result summary returned after creating a complete investment schedule.
class InvestmentScheduleResult {
  final int sipPlanId;
  final int financialItemId;
  final int totalInstallments;
  final int pastInstallments;
  final int futureInstallments;
  final int valuedPastInstallments;
  final int pendingValuationInstallments;
  final int confirmedInvestedPaise;
  final int futurePlannedPaise;
  final int totalUnitsMicroUnits;

  const InvestmentScheduleResult({
    required this.sipPlanId,
    required this.financialItemId,
    required this.totalInstallments,
    required this.pastInstallments,
    required this.futureInstallments,
    required this.valuedPastInstallments,
    required this.pendingValuationInstallments,
    required this.confirmedInvestedPaise,
    required this.futurePlannedPaise,
    required this.totalUnitsMicroUnits,
  });

  int get confirmedUnitsMicro => totalUnitsMicroUnits;
  int get valuedPastCount => valuedPastInstallments;
  int get pendingValuationCount => pendingValuationInstallments;
}
