/// Reads the "Transaction Details" tables of an NPS Transaction Statement (CRA
/// PDF, text rebuilt by `casTextFromPdf`). Everything runs on the device.
///
/// Money is paise, NAVs are rupees x 1,000,000 and units are x 10,000 (the
/// statement prints 4 decimals), exactly as the app stores them.
class NpsStmtRow {
  const NpsStmtRow(this.date, this.description, this.amountPaise, this.navMicro,
      this.unitsMicro);
  final DateTime date;
  final String description; // e.g. "Contribution for March,2026"
  final int amountPaise;
  final int navMicro;
  final int unitsMicro;
}

class NpsStmtScheme {
  NpsStmtScheme(this.name);
  final String name;
  final rows = <NpsStmtRow>[];

  /// Units held before the statement period (no amount or NAV is given).
  int openingUnitsMicro = 0;

  /// Rows that are not credits (redemptions, switches, ...): not imported.
  int ignored = 0;
}

/// One contribution: the same date and description across the schemes.
class NpsImportEntry {
  NpsImportEntry(this.date, this.description);
  final DateTime date;
  final String description;
  // scheme code -> (amount, nav, units)
  final parts = <String, ({int amountPaise, int navMicro, int unitsMicro})>{};
  int get amountPaise => parts.values.fold(0, (a, p) => a + p.amountPaise);
}

const _months = {
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, //
  'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
};

DateTime? _date(String s) {
  final m = RegExp(r'^(\d{2})-([A-Za-z]{3})-(\d{4})$').firstMatch(s);
  final mon = m == null ? null : _months[m.group(2)!.toLowerCase()];
  return mon == null
      ? null
      : DateTime(int.parse(m!.group(3)!), mon, int.parse(m.group(1)!));
}

int _scaled(String s, int scale) {
  // "5,869.20" -> exact integer, no floating point.
  final p = s.replaceAll(',', '').split('.');
  final frac = (p.length > 1 ? p[1] : '').padRight(4, '0');
  return int.parse(p[0]) * scale +
      int.parse(frac.substring(0, 4)) * scale ~/ 10000;
}

// The PDF text can come out one character at a time with no gap between the
// amount, NAV and units columns ("5 , 8 6 9 . 2 0 4 7 . 4 0 1 6 1 2 3 . 8 1 8 6").
// The columns have fixed decimals (2, 4, 4), which still splits them exactly.
String _tidy(String line) {
  final t = line.trim().split(RegExp(r'\s+'));
  if (t.isEmpty || t.where((w) => w.length == 1).length * 10 < t.length * 6) {
    return t.join(' ');
  }
  return line
      .trim()
      .replaceAll(RegExp(r' {3,}'), '\u0001')
      .replaceAll(' ', '')
      .replaceAll('\u0001', ' ');
}

const _nums = r'\s*([\d,]*\d\.\d{2})\s*(\d+\.\d{4})\s*([\d,]*\d\.\d{4})$';
const _dt = r'^(\d{2}-[A-Za-z]{3}-\d{4})\s*';
// A description ending in a year ("for March,2026") touches the amount, so
// the year is matched first; any other description ends in a non-digit.
final _rowYear = RegExp('$_dt(.*?[A-Za-z],\\s?\\d{4})$_nums');
final _rowText = RegExp('$_dt(.*?[^\\d,\\s])$_nums');
final _balance = RegExp(
    r'^\d{2}-[A-Za-z]{3}-\d{4}\s*Opening balance\s*([\d,]*\d\.\d{4})$',
    caseSensitive: false);
final _header = RegExp(r'^Date\s*Description\s*Amount', caseSensitive: false);

/// The schemes found under "Transaction Details", in statement order.
List<NpsStmtScheme> parseNpsStatement(String text) {
  final out = <NpsStmtScheme>[];
  NpsStmtScheme? cur;
  String? lastLine;
  var inDetails = false;
  for (final raw in text.split('\n')) {
    final line = _tidy(raw);
    if (line.isEmpty) continue;
    if (line.toLowerCase() == 'transaction details') {
      inDetails = true;
      lastLine = null;
      continue;
    }
    if (!inDetails) continue;
    if (_header.hasMatch(line)) {
      if (lastLine != null) out.add(cur = NpsStmtScheme(lastLine));
      continue;
    }
    final open = _balance.firstMatch(line);
    if (open != null && cur != null) {
      cur.openingUnitsMicro = _scaled(open.group(1)!, 10000);
      continue;
    }
    final r = _rowYear.firstMatch(line) ?? _rowText.firstMatch(line);
    final d = r == null ? null : _date(r.group(1)!);
    if (r != null && d != null && cur != null) {
      final desc = r.group(2)!;
      if (desc.toLowerCase().startsWith('by')) {
        cur.rows.add(NpsStmtRow(
            d,
            desc.substring(2).trim(),
            _scaled(r.group(3)!, 100),
            _scaled(r.group(4)!, 1000000),
            _scaled(r.group(5)!, 10000)));
      } else {
        cur.ignored++;
      }
      continue;
    }
    // Opening/Closing balance lines and the notes that follow are not names.
    if (!RegExp(r'balance|^\d{2}-', caseSensitive: false).hasMatch(line)) {
      lastLine = line;
    }
  }
  return out;
}

/// Joins the rows of the chosen schemes into contributions. [mapping] gives
/// the account's scheme code for each statement scheme name (null = skip).
List<NpsImportEntry> groupStatement(
    List<NpsStmtScheme> schemes, Map<String, String?> mapping) {
  final byKey = <String, NpsImportEntry>{};
  for (final s in schemes) {
    final code = mapping[s.name];
    if (code == null) continue;
    for (final r in s.rows) {
      final e = byKey.putIfAbsent(
          '${r.date.toIso8601String()}|${r.description}',
          () => NpsImportEntry(r.date, r.description));
      e.parts[code] = (
        amountPaise: (e.parts[code]?.amountPaise ?? 0) + r.amountPaise,
        navMicro: r.navMicro,
        unitsMicro: (e.parts[code]?.unitsMicro ?? 0) + r.unitsMicro,
      );
    }
  }
  return byKey.values.toList()..sort((a, b) => a.date.compareTo(b.date));
}
