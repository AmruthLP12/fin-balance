import 'recurring_deposit_service.dart' show nextDepositScheduledDate;

/// A monthly deduction into a PPF / SSS account. [first] may be any date: past
/// deductions are posted up to today. It ends after [installments] deductions,
/// or on [until] (inclusive), or never when both are null.
class SavingsPlan {
  final int amountPaise;
  final DateTime first;
  final int? installments;
  final DateTime? until;

  const SavingsPlan({
    required this.amountPaise,
    required this.first,
    this.installments,
    this.until,
  });

  int get day => first.day;

  /// Date of the last deduction, or null when the plan has no end.
  DateTime? get end {
    final n = installments;
    if (n == null) return until;
    var d = first;
    for (var i = 1; i < n; i++) {
      d = nextDepositScheduledDate(d, day, 1);
    }
    return d;
  }
}
