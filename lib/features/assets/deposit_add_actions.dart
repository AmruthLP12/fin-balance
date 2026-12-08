import 'package:flutter/material.dart';
import '../nps/nps_form.dart';
import '../savings/savings_form.dart';
import 'screens/deposit_form_screen.dart';

/// The add action for a Deposits sub-chip ('fixed_deposit', 'ppf', ...): a label
/// and how to open its form. Null for "All" and for chips not built yet.
///
/// The FD chip's + offers FD, NSC or Bonds; [select] moves the chip to the one
/// picked so the new record is visible.
({String label, void Function(BuildContext) open})? depositAddFor(String sub,
        {void Function(String)? select}) =>
    switch (sub) {
      'fixed_deposit' => (label: 'Add', open: (c) => _pickFixedKind(c, select)),
      'nsc' => (
          label: 'Add NSC',
          open: (c) => DepositFormScreen.show(c, subType: 'nsc')
        ),
      'bond' => (
          label: 'Add Bond',
          open: (c) => SavingsFormScreen.show(c, subType: 'bond')
        ),
      'recurring_deposit' => (
          label: 'Add RD',
          open: (c) => DepositFormScreen.show(c, recurring: true)
        ),
      'ppf' => (
          label: 'Add PPF',
          open: (c) => SavingsFormScreen.show(c, subType: 'ppf')
        ),
      'sss' => (
          label: 'Add SSS',
          open: (c) => SavingsFormScreen.show(c, subType: 'sss')
        ),
      'nps' => (label: 'Add NPS / APY', open: (c) => NpsFormScreen.show(c)),
      _ => null,
    };

/// Deposits chips that can hold records today; every other chip says "coming soon".
const depositChipsBuilt = {
  'all',
  'fixed_deposit',
  'recurring_deposit',
  'ppf',
  'sss',
  'nsc',
  'bond',
  'nps'
};

Future<void> _pickFixedKind(
    BuildContext context, void Function(String)? select) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, title, hint) in const [
            ('fixed_deposit', 'Fixed Deposit (FD)', 'Bank fixed deposit'),
            ('nsc', 'NSC', 'National Savings Certificate'),
            ('bond', 'Bonds', 'RBI Floating Rate Savings Bond 2020'),
          ])
            ListTile(
              title: Text(title),
              subtitle: Text(hint),
              onTap: () => Navigator.pop(c, value),
            ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  select?.call(choice);
  if (choice == 'bond') {
    await SavingsFormScreen.show(context, subType: 'bond');
  } else {
    await DepositFormScreen.show(context, subType: choice);
  }
}
