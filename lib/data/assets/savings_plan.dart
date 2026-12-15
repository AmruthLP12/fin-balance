import 'recurring_deposit_service.dart' show nextDepositScheduledDate;

/// How often a plan deducts, as stored in the schedule's `frequency`.
const planFrequencies = <String, int>{
  'monthly': 1,
  'quarterly': 3,
  'half_yearly': 6,
  'yearly': 12,
};

String frequencyLabel(String f) => switch (f) {
      'quarterly' => 'Quarterly',
      'half_yearly' => 'Half-yearly',
      'yearly' => 'Yearly',
      _ => 'Monthly',
    };

/// A recurring deduction into a PPF / SSS account or an insurance policy.
/// [first] may be any date: past deductions are posted up to today. It repeats
/// every [frequency] (monthly by default) on the same day, and ends after
/// [installments] deductions, or on [until] (inclusive), or never when both
/// are null.
class SavingsPlan {
  final int amountPaise;
  final DateTime first;
  final int? installments;
  final DateTime? until;
  final String frequency;

  const SavingsPlan({
    required this.amountPaise,
    required this.first,
    this.installments,
    this.until,
    this.frequency = 'monthly',
  });

  int get day => first.day;
  int get intervalMonths => planFrequencies[frequency] ?? 1;

  /// Date of the last deduction, or null when the plan has no end.
  DateTime? get end {
    final n = installments;
    if (n == null) return until;
    var d = first;
    for (var i = 1; i < n; i++) {
      d = nextDepositScheduledDate(d, day, intervalMonths);
    }
    return d;
  }
}
