import 'recurring_deposit_service.dart' show nextDepositScheduledDate;

/// The unit of a money-back repeat: every 5 years, 6 months or 90 days.
enum MoneyBackUnit { days, months, years }

String unitLabel(MoneyBackUnit u, int n) => switch (u) {
      MoneyBackUnit.days => n == 1 ? 'day' : 'days',
      MoneyBackUnit.months => n == 1 ? 'month' : 'months',
      MoneyBackUnit.years => n == 1 ? 'year' : 'years',
    };

/// Money an insurance policy pays back, on [first] and then every
/// [every] [unit], for [installments] refunds or until [until] (the policy's
/// valid-until date, inclusive).
class MoneyBackPlan {
  final int amountPaise;
  final DateTime first;
  final int every;
  final MoneyBackUnit unit;
  final DateTime? until;
  final int? installments;

  const MoneyBackPlan({
    required this.amountPaise,
    required this.first,
    required this.every,
    required this.unit,
    this.until,
    this.installments,
  });

  /// Date of the last refund: the Nth when [installments] is set, else [until].
  DateTime? get end {
    final n = installments;
    if (n == null) return until;
    var d = first;
    for (var i = 1; i < n; i++) {
      d = nextMoneyBackDate(d, first.day, frequency);
    }
    return d;
  }

  /// Stored in the schedule's `frequency`, e.g. `every_5_years`.
  String get frequency => 'every_${every}_${unit.name}';

  String get summary => 'every $every ${unitLabel(unit, every)}';
}

/// Reads a stored frequency back; null when it isn't a money-back one.
({int every, MoneyBackUnit unit})? parseMoneyBackFrequency(String f) {
  final m = RegExp(r'^every_(\d+)_(days|months|years)$').firstMatch(f);
  if (m == null) return null;
  return (
    every: int.parse(m.group(1)!),
    unit: MoneyBackUnit.values.byName(m.group(2)!)
  );
}

/// "every 5 years" for a stored frequency, or '' when it isn't a money-back one.
String moneyBackEvery(String frequency) {
  final f = parseMoneyBackFrequency(frequency);
  return f == null ? '' : 'every ${f.every} ${unitLabel(f.unit, f.every)}';
}

/// The date after [date] for a stored money-back frequency. Months and years keep
/// the first date's day ([scheduledDay], clamped to short months).
DateTime nextMoneyBackDate(DateTime date, int scheduledDay, String frequency) {
  final f = parseMoneyBackFrequency(frequency) ??
      (every: 1, unit: MoneyBackUnit.years);
  return switch (f.unit) {
    MoneyBackUnit.days => DateTime(date.year, date.month, date.day + f.every),
    MoneyBackUnit.months =>
      nextDepositScheduledDate(date, scheduledDay, f.every),
    MoneyBackUnit.years =>
      nextDepositScheduledDate(date, scheduledDay, f.every * 12),
  };
}
