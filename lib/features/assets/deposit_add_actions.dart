import 'package:flutter/material.dart';
import '../insurance/insurance_form.dart';
import '../nps/nps_form.dart';
import '../savings/savings_form.dart';
import 'screens/deposit_form_screen.dart';

/// The + action in Deposits: always a picker of every deposit type that has a
/// form. [select] moves the chip to the type picked so the new record is visible.
({String label, void Function(BuildContext) open}) depositAdd(
        {void Function(String)? select}) =>
    (label: 'Add', open: (c) => _pickKind(c, select));

/// Deposits chips that can hold records today; every other chip says "coming soon".
const depositChipsBuilt = {
  'all',
  'fixed_deposit',
  'recurring_deposit',
  'ppf',
  'sss',
  'nsc',
  'bond',
  'nps',
  'insurance'
};

const _kinds = [
  ('fixed_deposit', 'Fixed Deposit (FD)', 'Bank fixed deposit'),
  ('recurring_deposit', 'Recurring Deposit (RD)', 'Monthly deposit'),
  ('ppf', 'PPF', 'Public Provident Fund'),
  ('sss', 'SSS', 'Sukanya Samriddhi Scheme'),
  ('nsc', 'NSC', 'National Savings Certificate'),
  ('bond', 'Bonds', 'RBI Floating Rate Savings Bond 2020'),
  ('nps', 'NPS / APY', 'National Pension System or Atal Pension Yojana'),
  (
    'insurance',
    'Insurance',
    'Policy premiums: monthly, quarterly, half-yearly or yearly'
  ),
];

Future<void> _pickKind(
    BuildContext context, void Function(String)? select) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, title, hint) in _kinds)
              ListTile(
                title: Text(title),
                subtitle: Text(hint),
                onTap: () => Navigator.pop(c, value),
              ),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  select?.call(choice);
  switch (choice) {
    case 'bond' || 'ppf' || 'sss':
      await SavingsFormScreen.show(context, subType: choice);
    case 'nps':
      await NpsFormScreen.show(context);
    case 'insurance':
      await InsuranceFormScreen.show(context);
    case 'recurring_deposit':
      await DepositFormScreen.show(context, recurring: true);
    default:
      await DepositFormScreen.show(context, subType: choice);
  }
}
