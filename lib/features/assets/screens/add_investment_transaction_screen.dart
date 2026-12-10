import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/formatting/date_formatter.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/nav_providers.dart';
import '../../../core/scheduling/investment_schedule_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/nav/models/nav_models.dart';
import '../../../database/app_database.dart';
import '../../../database/precision/financial_precision.dart';

/// Full-screen form for adding an authoritative investment transaction:
/// Purchase, SIP, IDCW Reinvestment, IDCW Payout, Redemption, SWP, Switch In, Switch Out.
class AddInvestmentTransactionScreen extends ConsumerStatefulWidget {
  final FinancialItem holding;
  final List<SipPlan> sips;

  const AddInvestmentTransactionScreen({
    super.key,
    required this.holding,
    this.sips = const [],
  });

  static Future<bool?> push(
    BuildContext context, {
    required FinancialItem holding,
    List<SipPlan> sips = const [],
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddInvestmentTransactionScreen(
          holding: holding,
          sips: sips,
        ),
      ),
    );
  }

  @override
  ConsumerState<AddInvestmentTransactionScreen> createState() =>
      _AddInvestmentTransactionScreenState();
}

class _AddInvestmentTransactionScreenState
    extends ConsumerState<AddInvestmentTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  String _selectedType = 'investment_purchase';
  late DateTime _transactionDate;

  late TextEditingController _amountController;
  late TextEditingController _navController;
  late TextEditingController _unitsController;
  late TextEditingController _chargesController;
  late TextEditingController _notesController;
  late TextEditingController _installmentsController;
  ScheduleFrequency _frequency = ScheduleFrequency.monthly;

  int? _selectedSipId;
  int? _selectedLinkedHoldingId;
  MutualFundSearchResult? _selectedSwitchScheme;
  double? _switchSchemeNav;
  DateTime? _switchSchemeNavDate;
  String? _switchSchemeFundHouse;
  bool _isSaving = false;
  bool _isSyncing = false;
  bool _navEdited = false;
  String? _navNote;

  final Map<String, String> _typeLabels = {
    'investment_purchase': 'One-time Investment / Purchase',
    'sip_investment': 'SIP Investment',
    'dividend_reinvestment': 'Dividend — Units (IDCW Reinvestment)',
    'dividend_payout': 'Dividend — Amount (IDCW Payout)',
    'redemption': 'Redemption',
    'swp_withdrawal': 'SWP Withdrawal',
    'switch_in': 'Switch In',
    'switch_out': 'Switch Out',
  };

  @override
  void initState() {
    super.initState();
    _transactionDate = DateTime.now();
    _amountController = TextEditingController();
    _navController = TextEditingController();
    _unitsController = TextEditingController();
    _chargesController = TextEditingController(text: '0.00');
    _notesController = TextEditingController();
    _installmentsController = TextEditingController(text: '1');

    if (widget.sips.isNotEmpty) {
      _selectedSipId = widget.sips.first.id;
    }

    _loadNavForDate();
  }

  /// Prefills NAV from the NAV on (or before) the transaction date, falling back to
  /// the latest cached NAV. Never overwrites a NAV the user typed, and never invents one.
  Future<void> _loadNavForDate() async {
    if (_navEdited) return;
    final schemeCode = int.tryParse(widget.holding.externalCode ?? '');
    if (schemeCode == null || schemeCode <= 0) return;

    // One-time full history download (cached afterwards); offline just uses what is stored.
    try {
      await ref
          .read(navSyncServiceProvider)
          .getOrFetchSchemeDetails(schemeCode, includeHistoricalNav: true);
    } catch (_) {}
    if (!mounted || _navEdited) return;

    final dao = ref.read(databaseProvider).mutualFundDao;
    final onDate = await dao.getNavOnOrBefore(schemeCode, _transactionDate);
    int? navMicro = onDate?.navMicroPaise;
    DateTime? navDate = onDate?.navDate;
    if (navMicro == null || navMicro <= 0) {
      final scheme = await dao.getSchemeByCode(schemeCode);
      navMicro = scheme?.latestNavMicroPaise;
      navDate = scheme?.latestNavDate;
    }
    if (!mounted || _navEdited) return;

    setState(() {
      if (navMicro != null && navMicro > 0) {
        _navController.text =
            FinancialPrecision.microPaiseToNav(navMicro).toStringAsFixed(4);
        _navNote = navDate != null
            ? 'NAV as of ${DateFormatter.formatDate(navDate)}'
            : null;
        if (_amountController.text.trim().isNotEmpty) _syncUnitsFromAmount();
      } else {
        _navController.clear();
        _navNote = 'No NAV found for this date. Enter it manually.';
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _navController.dispose();
    _unitsController.dispose();
    _chargesController.dispose();
    _notesController.dispose();
    _installmentsController.dispose();
    super.dispose();
  }

  /// A purchase or SIP: the charges come out of the amount you enter, so
  /// Rs 1,000 with Rs 5 charges buys Rs 995 of units.
  bool get _chargesInsideAmount =>
      _selectedType == 'investment_purchase' ||
      _selectedType == 'sip_investment';

  double get _chargesRupees => _chargesInsideAmount
      ? (double.tryParse(_chargesController.text.trim()) ?? 0.0)
      : 0.0;

  void _syncUnitsFromAmount() {
    if (_isSyncing) return;
    _isSyncing = true;
    final amt = ((double.tryParse(_amountController.text.trim()) ?? 0.0) -
            _chargesRupees)
        .clamp(0.0, double.infinity);
    final nav = double.tryParse(_navController.text.trim()) ?? 0.0;
    if (nav > 0 && amt >= 0) {
      final units = amt / nav;
      _unitsController.text = units.toStringAsFixed(3);
    }
    _isSyncing = false;
  }

  void _syncAmountFromUnits() {
    if (_isSyncing) return;
    _isSyncing = true;
    final units = double.tryParse(_unitsController.text.trim()) ?? 0.0;
    final nav = double.tryParse(_navController.text.trim()) ?? 0.0;
    if (nav > 0 && units >= 0) {
      final amt = units * nav + _chargesRupees;
      _amountController.text = amt.toStringAsFixed(2);
    }
    _isSyncing = false;
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _transactionDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && mounted) {
      setState(() => _transactionDate = picked);
      await _loadNavForDate();
    }
  }

  void _showTransactionHelp(BuildContext context, bool isDark) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusMd)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            final helpItems = [
              (
                title: 'One-time Investment / Purchase',
                desc:
                    'Lump-sum purchase of units using cash capital. Increases holding units and invested capital.',
                icon: Icons.add_shopping_cart_rounded,
                color: AppColors.brandPrimary,
              ),
              (
                title: 'SIP Investment',
                desc:
                    'Recurring investment. Set the frequency and number of installments to also plan the remaining ones; this entry is recorded as the first installment and ticks off the matching planned one.',
                icon: Icons.alarm_on_rounded,
                color: AppColors.brandPrimary,
              ),
              (
                title: 'IDCW Reinvestment',
                desc:
                    'Dividend declared by the mutual fund scheme is used to purchase additional units. Increases units held with no cash payout.',
                icon: Icons.autorenew_rounded,
                color: AppColors.brandPrimary,
              ),
              (
                title: 'IDCW Payout',
                desc:
                    'Dividend paid directly as cash into your bank account. Recorded as an income inflow while your units held remain unchanged.',
                icon: Icons.payments_outlined,
                color: AppColors.asset,
              ),
              (
                title: 'Redemption',
                desc:
                    'Selling mutual fund units for cash back to your bank account. Reduces units held and generates cash inflow.',
                icon: Icons.money_off_csred_rounded,
                color: AppColors.asset,
              ),
              (
                title: 'SWP Withdrawal',
                desc:
                    'Systematic periodic withdrawal from your holding. Set the frequency and number of installments to plan the remaining withdrawals; this entry is recorded as the first one.',
                icon: Icons.outbox_rounded,
                color: AppColors.asset,
              ),
              (
                title: 'Switch Out',
                desc:
                    'Transferring units and capital out of this fund into another target fund scheme. Reduces units held here.',
                icon: Icons.swap_horiz_rounded,
                color: AppColors.liability,
              ),
              (
                title: 'Switch In',
                desc:
                    'Transferring units and capital into this fund from another source fund scheme. Increases units held here.',
                icon: Icons.swap_horiz_rounded,
                color: AppColors.brandPrimary,
              ),
            ];

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Transaction Type Explanations',
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: helpItems.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, idx) {
                      final item = helpItems[idx];
                      return Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkBackground.withValues(alpha: 0.6)
                              : AppColors.lightBackground,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child:
                                  Icon(item.icon, size: 20, color: item.color),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: AppTypography.titleMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.desc,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: isDark
                                          ? AppColors.darkTextMuted
                                          : AppColors.lightTextMuted,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openSchemePicker() async {
    final picked = await showDialog<MutualFundSearchResult>(
      context: context,
      builder: (_) => const _SchemePickerSearchDialog(),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedSwitchScheme = picked;
        _switchSchemeFundHouse = picked.fundHouse;
      });

      // Fetch latest NAV for selected scheme
      try {
        final syncService = ref.read(navSyncServiceProvider);
        final details =
            await syncService.getOrFetchSchemeDetails(picked.schemeCode);
        if (details != null && details.latestNav != null && mounted) {
          setState(() {
            _switchSchemeNav = FinancialPrecision.microPaiseToNav(
                details.latestNav!.navMicroPaise);
            _switchSchemeNavDate = details.latestNav!.date;
            if (details.fundHouse != null) {
              _switchSchemeFundHouse = details.fundHouse;
            }
          });
        }
      } catch (_) {
        final db = ref.read(databaseProvider);
        final s = await db.mutualFundDao.getSchemeByCode(picked.schemeCode);
        if (s != null && s.latestNavMicroPaise != null && mounted) {
          setState(() {
            _switchSchemeNav =
                FinancialPrecision.microPaiseToNav(s.latestNavMicroPaise!);
            _switchSchemeNavDate = s.latestNavDate;
            if (s.fundHouse != null) {
              _switchSchemeFundHouse = s.fundHouse;
            }
          });
        }
      }
    }
  }

  Future<void> _save() async {
    var plannedOnly = false;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedType == 'switch_in' || _selectedType == 'switch_out') {
      if (_selectedSwitchScheme == null && _selectedLinkedHoldingId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _selectedType == 'switch_out'
                  ? 'Please select the destination scheme to switch into.'
                  : 'Please select the source scheme to switch out from.',
            ),
            backgroundColor: AppColors.liability,
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      final db = ref.read(databaseProvider);
      final txDao = ref.read(transactionsDaoProvider);

      final grossAmountRupees = double.parse(_amountController.text.trim());
      final grossAmountPaise =
          FinancialPrecision.rupeesToPaise(grossAmountRupees);

      final chargesRupees =
          double.tryParse(_chargesController.text.trim()) ?? 0.0;
      final chargesPaise = FinancialPrecision.rupeesToPaise(chargesRupees);

      if (_chargesInsideAmount && chargesPaise >= grossAmountPaise) {
        throw ArgumentError('Charges must be less than the amount.');
      }
      // Purchases and SIPs: what is invested is the amount less charges; the
      // cash that leaves your account is still the amount you entered.
      final investedPaise = _chargesInsideAmount
          ? grossAmountPaise - chargesPaise
          : grossAmountPaise;

      final navDouble = double.tryParse(_navController.text.trim()) ?? 0.0;
      final navMicroPaise = FinancialPrecision.navToMicroPaise(navDouble);

      final unitsDouble = double.tryParse(_unitsController.text.trim()) ?? 0.0;
      final unitsMicro = FinancialPrecision.unitsToMicroUnits(unitsDouble);

      final notes = _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null;

      // Handle Switch between holdings
      if (_selectedType == 'switch_in' || _selectedType == 'switch_out') {
        int targetHoldingId;
        String targetSchemeName = '';

        if (_selectedSwitchScheme != null) {
          targetSchemeName = _selectedSwitchScheme!.schemeName;
          final existing = await (db.select(db.financialItems)
                ..where((tbl) =>
                    tbl.profileId.equals(widget.holding.profileId) &
                    tbl.externalCode
                        .equals(_selectedSwitchScheme!.schemeCode.toString())))
              .get();

          if (existing.isNotEmpty) {
            targetHoldingId = existing.first.id;
          } else {
            // Auto-create new asset holding record with 0 initial contribution
            targetHoldingId = await db.financialItemsDao.insertItem(
              FinancialItemsCompanion(
                profileId: drift.Value(widget.holding.profileId),
                categoryId: drift.Value(widget.holding.categoryId),
                name: drift.Value(_selectedSwitchScheme!.schemeName),
                itemType: const drift.Value('asset'),
                subType: const drift.Value('mutual_fund'),
                externalCode:
                    drift.Value(_selectedSwitchScheme!.schemeCode.toString()),
                notes: drift.Value(_switchSchemeFundHouse ??
                    _selectedSwitchScheme!.fundHouse ??
                    'Direct Mutual Fund'),
                initialValuePaise: const drift.Value(0),
                currentValuationPaise: const drift.Value(0),
                unitCountMicroUnits: const drift.Value(0),
                startDate: drift.Value(_transactionDate),
                status: const drift.Value('active'),
              ),
            );
          }
        } else {
          targetHoldingId = _selectedLinkedHoldingId!;
          final h = await db.financialItemsDao.getItemById(targetHoldingId);
          targetSchemeName = h?.name ?? 'Other Scheme';
        }

        final sourceId =
            _selectedType == 'switch_out' ? widget.holding.id : targetHoldingId;
        final destId =
            _selectedType == 'switch_in' ? widget.holding.id : targetHoldingId;
        final sourceName = _selectedType == 'switch_out'
            ? widget.holding.name
            : targetSchemeName;
        final destName = _selectedType == 'switch_in'
            ? widget.holding.name
            : targetSchemeName;

        int destNavMicro = navMicroPaise;
        if (_switchSchemeNav != null && _switchSchemeNav! > 0) {
          destNavMicro = FinancialPrecision.navToMicroPaise(_switchSchemeNav!);
        } else {
          final destHolding = await db.financialItemsDao.getItemById(destId);
          if (destHolding != null) {
            final sCode = int.tryParse(destHolding.externalCode ?? '');
            if (sCode != null) {
              final s = await db.mutualFundDao.getSchemeByCode(sCode);
              if (s != null &&
                  s.latestNavMicroPaise != null &&
                  s.latestNavMicroPaise! > 0) {
                destNavMicro = s.latestNavMicroPaise!;
              }
            }
          }
        }

        final sNav =
            _selectedType == 'switch_out' ? navMicroPaise : destNavMicro;
        final dNav =
            _selectedType == 'switch_in' ? navMicroPaise : destNavMicro;

        final netTransferPaise = (grossAmountPaise - chargesPaise)
            .clamp(0, double.maxFinite.toInt());
        final destUnitsMicro = FinancialPrecision.calculateUnitsPurchased(
          amountPaise: netTransferPaise,
          navMicroPaise: dNav,
        );
        final sourceUnitsMicro = _selectedType == 'switch_out'
            ? unitsMicro
            : FinancialPrecision.calculateUnitsPurchased(
                amountPaise: grossAmountPaise,
                navMicroPaise: sNav,
              );

        final sNotes = notes != null
            ? '$notes • Switched out to $destName'
            : 'Switched out to $destName';
        final dNotes = notes != null
            ? '$notes • Switched in from $sourceName'
            : 'Switched in from $sourceName';

        await txDao.recordSwitchBetweenHoldings(
          profileId: widget.holding.profileId,
          sourceItemId: sourceId,
          destItemId: destId,
          categoryId: widget.holding.categoryId,
          transactionDate: _transactionDate,
          switchAmountPaise: grossAmountPaise,
          chargesPaise: chargesPaise,
          sourceUnitsMicroUnits: sourceUnitsMicro,
          sourceNavMicroPaise: sNav,
          destUnitsMicroUnits: destUnitsMicro,
          destNavMicroPaise: dNav,
          sourceNotes: sNotes,
          destNotes: dNotes,
        );

        ref.invalidate(activeProfileAssetsProvider);
      } else {
        // Standard investment transaction. SIP / SWP can also plan the remaining
        // installments of a schedule; the entered one is recorded as installment #1.
        final isSip = _selectedType == 'sip_investment';
        final isSwp = _selectedType == 'swp_withdrawal';
        final count = (isSip || isSwp) ? _installmentCount : 1;
        final day = DateTime.utc(_transactionDate.year, _transactionDate.month,
            _transactionDate.day);
        final schemeCode = int.tryParse(widget.holding.externalCode ?? '') ?? 0;
        // A schedule starting in the future only plans installments; nothing
        // is deducted or recorded until each date arrives.
        final now = DateTime.now();
        plannedOnly = count > 1 &&
            (isSip || isSwp) &&
            day.isAfter(DateTime.utc(now.year, now.month, now.day));
        if (count > 1 && schemeCode <= 0) {
          throw ArgumentError(
              'This holding has no scheme code, so a schedule cannot be created.');
        }

        await db.transaction(() async {
          final sipsDao = ref.read(sipsDaoProvider);
          final swpsDao = ref.read(swpsDaoProvider);

          int? sipId = isSip ? _selectedSipId : null;
          int? swpId;
          if (isSwp) {
            final plans = await swpsDao.getSwpsByHolding(widget.holding.id);
            swpId = plans.where((p) => p.status == 'active').firstOrNull?.id;
          }

          if (count > 1 && isSip) {
            if (sipId != null) {
              await sipsDao.addSchedulePeriod(
                sipPlanId: sipId,
                effectiveFrom: day,
                amountPaise: grossAmountPaise,
                deductionDay: day.day,
                frequency: _frequency.name,
                installmentCount: count,
              );
            } else {
              sipId = await sipsDao.createSipWithPeriod(
                profileId: widget.holding.profileId,
                schemeCode: schemeCode,
                name: '${widget.holding.name} (SIP)',
                startDate: day,
                amountPaise: grossAmountPaise,
                deductionDay: day.day,
                frequency: _frequency.name,
                installmentCount: count,
                financialItemId: widget.holding.id,
              );
            }
          } else if (count > 1 && isSwp) {
            if (swpId != null) {
              await swpsDao.addSchedulePeriod(
                swpPlanId: swpId,
                effectiveFrom: day,
                withdrawalMode: 'amount',
                amountPaise: grossAmountPaise,
                deductionDay: day.day,
                frequency: _frequency.name,
                installmentCount: count,
              );
            } else {
              swpId = await swpsDao.createSwpWithPeriod(
                profileId: widget.holding.profileId,
                schemeCode: schemeCode,
                name: '${widget.holding.name} (SWP)',
                withdrawalMode: 'amount',
                startDate: day,
                amountPaise: grossAmountPaise,
                deductionDay: day.day,
                frequency: _frequency.name,
                installmentCount: count,
                financialItemId: widget.holding.id,
              );
            }
          }

          if (plannedOnly) return;
          final txId = await txDao.recordInvestmentTransaction(
            profileId: widget.holding.profileId,
            financialItemId: widget.holding.id,
            categoryId: widget.holding.categoryId,
            transactionType: _selectedType,
            transactionDate: _transactionDate,
            amountPaise: investedPaise,
            chargesPaise: chargesPaise,
            unitsMicroUnits: unitsMicro,
            unitPriceMicroPaise: navMicroPaise,
            sipPlanId: sipId,
            swpPlanId: swpId,
            notes: notes,
          );

          // Tick off the matching planned installment.
          if (sipId != null) {
            await sipsDao.linkTransactionToInstallment(
              sipPlanId: sipId,
              transactionId: txId,
              transactionDate: _transactionDate,
              amountPaise: investedPaise,
              navMicroPaise: navMicroPaise,
              unitsMicroUnits: unitsMicro,
            );
          } else if (swpId != null) {
            await swpsDao.linkTransactionToInstallment(
              swpPlanId: swpId,
              transactionId: txId,
              transactionDate: _transactionDate,
              amountPaise: investedPaise,
              navMicroPaise: navMicroPaise,
              unitsMicroUnits: unitsMicro,
            );
          }
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(plannedOnly
                ? 'Planned $_installmentCount installments from the start date.'
                : _isRecurringType && _installmentCount > 1
                    ? 'Recorded and planned ${_installmentCount - 1} more installments.'
                    : 'Transaction recorded successfully.'),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving transaction: $e'),
            backgroundColor: AppColors.liability,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  /// Market-aware hint for the charges field (Indian mutual funds).
  String _chargesHint(bool isRedemptionLike) {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    switch (_selectedType) {
      case 'investment_purchase':
      case 'sip_investment':
        final charges = double.tryParse(_chargesController.text.trim()) ?? 0;
        final stamp = amount * 0.00005; // 0.005% stamp duty on purchases
        return amount > 0 && charges > 0 && charges < amount
            ? 'Charges come out of the amount: ${CurrencyFormatter.formatPaise(FinancialPrecision.rupeesToPaise(amount))} pays ${CurrencyFormatter.formatPaise(FinancialPrecision.rupeesToPaise(amount - charges))} of units. Stamp duty is typically 0.005%.'
            : amount > 0
                ? 'Charges come out of the amount, so units are bought with the rest. Stamp duty is typically 0.005% (about ${CurrencyFormatter.formatPaise(FinancialPrecision.rupeesToPaise(stamp))}).'
                : 'Charges come out of the amount, so units are bought with the rest. Stamp duty is typically 0.005%.';
      case 'switch_in':
        return 'Charges are deducted from the amount switched in.';
      case 'redemption':
      case 'swp_withdrawal':
      case 'switch_out':
        return 'Exit load, STT (0.001% on equity funds) and TDS, if any, are deducted from gross proceeds.';
      case 'dividend_payout':
        return 'TDS, if any, is deducted from the payout.';
      default:
        return isRedemptionLike
            ? 'Charges are deducted from gross proceeds.'
            : 'Charges increase effective cash outflow.';
    }
  }

  bool get _isRecurringType =>
      _selectedType == 'sip_investment' || _selectedType == 'swp_withdrawal';

  int get _installmentCount =>
      (int.tryParse(_installmentsController.text.trim()) ?? 1).clamp(1, 600);

  Widget _buildScheduleFields(bool isDark) {
    final isSip = _selectedType == 'sip_investment';
    final count = _installmentCount;
    final noun = isSip ? 'SIP' : 'SWP';

    String summary;
    if (count <= 1) {
      summary = 'Records this one installment only.';
    } else {
      final dates = InvestmentScheduleService.generateScheduleDates(
        startDate: _transactionDate,
        installmentCount: count,
        frequency: _frequency,
        weekendToMonday: isSip,
      );
      summary = 'Records this installment now and plans ${count - 1} more '
          '${_frequency.label.toLowerCase()} $noun installments, '
          'the last on ${DateFormatter.formatDate(dates.last)}.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Frequency',
          style:
              AppTypography.labelMedium.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<ScheduleFrequency>(
          initialValue: _frequency,
          isExpanded: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: [
            for (final f in ScheduleFrequency.values)
              if (f != ScheduleFrequency.oneTime)
                DropdownMenuItem(value: f, child: Text(f.label)),
          ],
          onChanged: (f) => setState(() => _frequency = f ?? _frequency),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Number of Installments',
          style:
              AppTypography.labelMedium.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _installmentsController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            helperText: summary,
            helperMaxLines: 3,
          ),
          onChanged: (_) => setState(() {}),
          validator: (v) {
            final n = int.tryParse((v ?? '').trim());
            if (n == null || n < 1 || n > 600) return 'Enter 1 to 600';
            return null;
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final availableUnits = FinancialPrecision.microUnitsToUnits(
        widget.holding.unitCountMicroUnits);

    final isRedemptionLike = _selectedType == 'redemption' ||
        _selectedType == 'swp_withdrawal' ||
        _selectedType == 'switch_out';

    final isDividendPayout = _selectedType == 'dividend_payout';
    final isDividendReinvest = _selectedType == 'dividend_reinvestment';

    final allHoldingsAsync = ref.watch(activeProfileAssetsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Investment Transaction'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Holding info banner
                    FinCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.holding.name,
                                  style: AppTypography.titleMedium.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Current Units: ${availableUnits.toStringAsFixed(4)} • Value: ${CurrencyFormatter.formatPaise(widget.holding.currentValuationPaise)}',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextMuted
                                        : AppColors.lightTextMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Transaction Type Selector with Contextual Help
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Transaction Type',
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelMedium.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.help_outline_rounded,
                              size: 16, color: AppColors.brandPrimary),
                          label: const Text(
                            'Explain Types',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.brandPrimary,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () =>
                              _showTransactionHelp(context, isDark),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedType,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      isExpanded: true,
                      items: _typeLabels.entries.map((e) {
                        return DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedType = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Linked SIP selector if SIP type
                    if (_selectedType == 'sip_investment' &&
                        widget.sips.isNotEmpty) ...[
                      Text(
                        'Linked SIP',
                        style: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      DropdownButtonFormField<int>(
                        initialValue: _selectedSipId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                        items: widget.sips.map((sip) {
                          return DropdownMenuItem(
                            value: sip.id,
                            child: Text(
                              '${sip.name} (${sip.status})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setState(() => _selectedSipId = val),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Linked Scheme Selector if Switch
                    if (_selectedType == 'switch_in' ||
                        _selectedType == 'switch_out') ...[
                      Text(
                        _selectedType == 'switch_in'
                            ? 'Source Scheme (Switching Out From)'
                            : 'Destination Scheme (Switching In To)',
                        style: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (_selectedSwitchScheme == null) ...[
                        OutlinedButton.icon(
                          icon: const Icon(Icons.search_rounded),
                          label: Text(
                            _selectedType == 'switch_in'
                                ? 'Search & Select Source Scheme'
                                : 'Search & Select Destination Scheme',
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 16),
                            alignment: Alignment.centerLeft,
                          ),
                          onPressed: _openSchemePicker,
                        ),
                      ] else ...[
                        allHoldingsAsync.when(
                          data: (holdings) {
                            final isExisting = holdings.any((h) =>
                                h.externalCode ==
                                _selectedSwitchScheme!.schemeCode.toString());

                            return FinCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _selectedSwitchScheme!.schemeName,
                                          style: AppTypography.titleMedium
                                              .copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      TextButton.icon(
                                        icon: const Icon(Icons.edit_outlined,
                                            size: 14),
                                        label: const Text('Change'),
                                        onPressed: _openSchemePicker,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _switchSchemeFundHouse ??
                                        _selectedSwitchScheme!.fundHouse ??
                                        'Direct Mutual Fund',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: isDark
                                          ? AppColors.darkTextMuted
                                          : AppColors.lightTextMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if (_switchSchemeNav != null &&
                                          _switchSchemeNav! > 0)
                                        Text(
                                          'Latest NAV: ₹${_switchSchemeNav!.toStringAsFixed(4)}${_switchSchemeNavDate != null ? " (${DateFormatter.formatDate(_switchSchemeNavDate!)})" : ""}',
                                          style:
                                              AppTypography.labelSmall.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.brandPrimary,
                                          ),
                                        ),
                                      StatusBadge(
                                        label: isExisting
                                            ? 'PORTFOLIO HOLDING'
                                            : 'NEW HOLDING TO BE CREATED',
                                        type: isExisting
                                            ? BadgeType.asset
                                            : BadgeType.neutral,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Transaction Date
                    Text(
                      'Transaction Date',
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    InkWell(
                      onTap: _selectDate,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 14),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormatter.formatDate(_transactionDate),
                              style: AppTypography.bodyMedium,
                            ),
                            const Icon(Icons.calendar_today_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Frequency & installments for recurring types
                    if (_isRecurringType) ...[
                      _buildScheduleFields(isDark),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Amount Field
                    Text(
                      isDividendPayout
                          ? 'Dividend Amount (₹)'
                          : (isDividendReinvest
                              ? 'Reinvested Dividend Value (₹)'
                              : (isRedemptionLike
                                  ? 'Gross Redemption Amount (₹)'
                                  : 'Investment Amount (₹)')),
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) {
                        _syncUnitsFromAmount();
                        setState(() {});
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter amount';
                        }
                        final n = double.tryParse(value.trim());
                        if (n == null || n < 0) return 'Must be a valid amount';
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // NAV Field (hidden only if dividend payout where NAV does not matter)
                    if (!isDividendPayout) ...[
                      Text(
                        'Applicable NAV (₹)',
                        style: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextFormField(
                        controller: _navController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          prefixText: '₹ ',
                          border: const OutlineInputBorder(),
                          helperText: [
                            if (_navNote != null) _navNote!,
                            'Use the NAV applicable to your order (cut-off is usually 3 PM).',
                          ].join('\n'),
                          helperMaxLines: 3,
                        ),
                        onChanged: (_) {
                          _navEdited = true;
                          _syncUnitsFromAmount();
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter NAV';
                          }
                          final n = double.tryParse(value.trim());
                          if (n == null || n <= 0) {
                            return 'Must be positive NAV';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Units Field
                      Text(
                        isRedemptionLike
                            ? 'Units Being Redeemed'
                            : 'Units Allotted / Received',
                        style: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextFormField(
                        controller: _unitsController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          helperText: isRedemptionLike
                              ? 'Available: ${availableUnits.toStringAsFixed(3)} units'
                              : null,
                          suffixIcon: isRedemptionLike
                              ? TextButton(
                                  onPressed: () {
                                    _unitsController.text =
                                        availableUnits.toStringAsFixed(6);
                                    _syncAmountFromUnits();
                                    setState(() {});
                                  },
                                  child: const Text('All'),
                                )
                              : null,
                        ),
                        onChanged: (_) => _syncAmountFromUnits(),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter units';
                          }
                          final n = double.tryParse(value.trim());
                          if (n == null || n <= 0) {
                            return 'Must be greater than 0';
                          }
                          if (isRedemptionLike && n > availableUnits + 0.0001) {
                            return 'Cannot redeem more than available (${availableUnits.toStringAsFixed(4)} units)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Mandatory Section 6: Charges Field (Optional, default 0)
                    Text(
                      'Transaction Charges / Fees (₹)',
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _chargesController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) {
                        _syncUnitsFromAmount();
                        setState(() {});
                      },
                      decoration: InputDecoration(
                        prefixText: '₹ ',
                        hintText: '0.00',
                        border: const OutlineInputBorder(),
                        helperText: _chargesHint(isRedemptionLike),
                        helperMaxLines: 3,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final n = double.tryParse(value.trim());
                        if (n == null || n < 0) return 'Must be non-negative';
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Notes / Remarks
                    Text(
                      'Notes / Remarks (Optional)',
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'e.g. STT paid, quarterly rebalance, etc.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    FilledButton.icon(
                      onPressed: _isSaving ? null : _save,
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Record Transaction'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SchemePickerSearchDialog extends ConsumerStatefulWidget {
  const _SchemePickerSearchDialog();

  @override
  ConsumerState<_SchemePickerSearchDialog> createState() =>
      _SchemePickerSearchDialogState();
}

class _SchemePickerSearchDialogState
    extends ConsumerState<_SchemePickerSearchDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resultsAsync = _query.length >= 3
        ? ref.watch(schemeSearchResultsProvider(_query))
        : null;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 550, maxHeight: 600),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Search mutual fund scheme...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (val) => setState(() => _query = val.trim()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _query.length < 3
                  ? Center(
                      child: Text(
                        'Type at least 3 characters to search...',
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextMuted
                              : AppColors.lightTextMuted,
                        ),
                      ),
                    )
                  : resultsAsync?.when(
                        data: (results) {
                          if (results.isEmpty) {
                            return Center(
                              child: Text(
                                'No schemes found matching "$_query"',
                                style: AppTypography.bodySmall,
                              ),
                            );
                          }
                          return ListView.separated(
                            itemCount: results.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (ctx, idx) {
                              final item = results[idx];
                              return ListTile(
                                title: Text(
                                  item.schemeName,
                                  style: AppTypography.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  item.fundHouse ?? 'Direct Mutual Fund',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextMuted
                                        : AppColors.lightTextMuted,
                                  ),
                                ),
                                trailing: const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 14),
                                onTap: () => Navigator.pop(context, item),
                              );
                            },
                          );
                        },
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(
                          child: Text(
                            'Error searching schemes: $e',
                            style: AppTypography.bodySmall
                                .copyWith(color: AppColors.liability),
                          ),
                        ),
                      ) ??
                      const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
