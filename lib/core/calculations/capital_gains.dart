import '../../database/app_database.dart';

/// Short and long term gains for one holding (mutual fund or stock), by the
/// first-in-first-out rule: a sale uses up the oldest units first. Units held
/// for more than 365 days are long term, the rest short term.
class CapitalGains {
  const CapitalGains({
    this.shortUnits = 0,
    this.longUnits = 0,
    this.shortUnrealisedPaise = 0,
    this.longUnrealisedPaise = 0,
    this.shortRealisedPaise = 0,
    this.longRealisedPaise = 0,
    this.soldUnits = 0,
    this.soldCostPaise = 0,
    this.soldProceedsPaise = 0,
  });

  /// Units still held, in micro-units, by age.
  final int shortUnits, longUnits;

  /// Value now minus cost of the units still held.
  final int shortUnrealisedPaise, longUnrealisedPaise;

  /// Proceeds minus cost of the units already sold, by how long each was held.
  final int shortRealisedPaise, longRealisedPaise;

  /// Everything sold so far: units, their cost and what they fetched.
  final int soldUnits, soldCostPaise, soldProceedsPaise;

  int get unrealisedPaise => shortUnrealisedPaise + longUnrealisedPaise;
  int get realisedPaise => shortRealisedPaise + longRealisedPaise;
}

const _buys = {'investment_purchase', 'sip_investment', 'switch_in'};
const _sells = {'redemption', 'swp_withdrawal', 'switch_out'};

class _Lot {
  _Lot(this.date, this.units, this.cost);
  final DateTime date;
  int units; // micro-units
  int cost; // paise
}

bool _isLong(DateTime bought, DateTime at) =>
    at.difference(bought).inDays > 365;

/// [currentValuePaise] is what the units still held are worth now.
CapitalGains computeCapitalGains(
  List<Transaction> transactions, {
  required int currentValuePaise,
  DateTime? asOf,
}) {
  final now = asOf ?? DateTime.now();
  final txs = [...transactions]..sort((a, b) {
      final c = a.transactionDate.compareTo(b.transactionDate);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final lots = <_Lot>[];
  var shortReal = 0,
      longReal = 0,
      soldUnits = 0,
      soldCost = 0,
      soldProceeds = 0;

  for (final t in txs) {
    final type = t.transactionType.toLowerCase();
    final units = t.unitsMicroUnits ?? 0;
    if (units <= 0) continue;
    if (_buys.contains(type)) {
      lots.add(_Lot(t.transactionDate, units, t.amountPaise + t.chargesPaise));
    } else if (type == 'dividend_reinvestment') {
      lots.add(_Lot(t.transactionDate, units, 0)); // free units
    } else if (_sells.contains(type)) {
      final proceeds = t.netAmountPaise ?? (t.amountPaise - t.chargesPaise);
      var left = units;
      while (left > 0 && lots.isNotEmpty) {
        final lot = lots.first;
        final take = left < lot.units ? left : lot.units;
        final cost = take == lot.units
            ? lot.cost
            : (lot.cost * take / lot.units).round();
        final got = (proceeds * take / units).round();
        if (_isLong(lot.date, t.transactionDate)) {
          longReal += got - cost;
        } else {
          shortReal += got - cost;
        }
        soldUnits += take;
        soldCost += cost;
        soldProceeds += got;
        lot.units -= take;
        lot.cost -= cost;
        left -= take;
        if (lot.units == 0) lots.removeAt(0);
      }
    }
  }

  var shortUnits = 0, longUnits = 0, shortCost = 0, longCost = 0;
  for (final l in lots) {
    if (_isLong(l.date, now)) {
      longUnits += l.units;
      longCost += l.cost;
    } else {
      shortUnits += l.units;
      shortCost += l.cost;
    }
  }
  final held = shortUnits + longUnits;
  final shortValue =
      held == 0 ? 0 : (currentValuePaise * shortUnits / held).round();
  final longValue = held == 0 ? 0 : currentValuePaise - shortValue;

  return CapitalGains(
    shortUnits: shortUnits,
    longUnits: longUnits,
    shortUnrealisedPaise: held == 0 ? 0 : shortValue - shortCost,
    longUnrealisedPaise: held == 0 ? 0 : longValue - longCost,
    shortRealisedPaise: shortReal,
    longRealisedPaise: longReal,
    soldUnits: soldUnits,
    soldCostPaise: soldCost,
    soldProceedsPaise: soldProceeds,
  );
}
