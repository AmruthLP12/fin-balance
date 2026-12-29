import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../database/precision/financial_precision.dart';
import 'models/nav_models.dart';
import 'nav_provider.dart';
import 'nav_sync_service.dart';

/// Tertiary fallback provider: Official AMFI NAV text file.
/// Endpoint: https://portal.amfiindia.com/spages/NAVAll.txt
/// Format: Semicolon delimited lines:
/// Scheme Code;ISIN Div Payout/ ISIN Growth;ISIN Div Reinvestment;Scheme Name;Plan;Option;Net Asset Value;Date
class AmfiProvider implements NavProvider {
  final Dio _dio;

  /// Our price service, which keeps AMFI's latest NAVs; null when this build
  /// has none configured.
  final Dio? _api;

  static const _url = String.fromEnvironment('PRICES_API_URL');
  static const _key = String.fromEnvironment('PRICES_API_KEY');

  AmfiProvider({Dio? dio, Dio? api})
      : _api = api ??
            (_url.isEmpty
                ? null
                : Dio(BaseOptions(
                    baseUrl: _url,
                    connectTimeout: const Duration(seconds: 12),
                    receiveTimeout: const Duration(seconds: 20),
                    headers: {'x-api-key': _key},
                  ))),
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://portal.amfiindia.com',
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
                headers: {
                  if (!kIsWeb)
                    'User-Agent':
                        'FinBalance/1.0 (Android; Offline-First Personal Finance)',
                },
              ),
            );

  Future<String?>? _file;
  DateTime _fileAt = DateTime(0);

  /// The whole NAV file, kept for a few minutes so refreshing several funds
  /// downloads it once. A failed download is not kept.
  Future<String?> _navAll() {
    if (_file != null && DateTime.now().difference(_fileAt).inMinutes < 5) {
      return _file!;
    }
    _fileAt = DateTime.now();
    return _file = _dio
        .get<String>('/spages/NAVAll.txt',
            options: Options(responseType: ResponseType.plain))
        .then<String?>((r) => r.statusCode == 200 ? r.data : null)
        .catchError((Object _) {
      _file = null;
      return null;
    });
  }

  @override
  String get providerId => 'amfi';

  @override
  String get providerName => 'AMFI India';

  @override
  Future<bool> isAvailable() async {
    try {
      final response = await _dio.get<dynamic>(
        '/spages/NAVAll.txt',
        options: Options(
          headers: {'Range': 'bytes=0-512'},
        ),
      );
      return response.statusCode == 200 || response.statusCode == 206;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<MutualFundSearchResult>> searchSchemes(String query) async {
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return [];

    try {
      final response = await _dio.get<String>(
        '/spages/NAVAll.txt',
        options: Options(responseType: ResponseType.plain),
      );

      if (response.statusCode != 200 || response.data == null) {
        return [];
      }

      final results = <MutualFundSearchResult>[];
      final lines = response.data!.split('\n');

      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || !trimmed.contains(';')) continue;

        final parts = trimmed.split(';');
        if (parts.length >= 6) {
          final schemeCode = int.tryParse(parts[0].trim());
          final schemeName = parts[3].trim();

          if (schemeCode != null && schemeName.toLowerCase().contains(clean)) {
            results.add(
              MutualFundSearchResult(
                schemeCode: schemeCode,
                schemeName: schemeName,
                planType: MutualFundSearchResult.detectPlanType(schemeName),
                optionType: MutualFundSearchResult.detectOptionType(schemeName),
              ),
            );
            if (results.length >= 50) break; // Sensible limit
          }
        }
      }
      return results;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<MutualFundSchemeDetail?> getSchemeDetails(
    int schemeCode, {
    bool includeHistoricalNav = false,
  }) async {
    if (schemeCode <= 0) return null;

    try {
      final past = includeHistoricalNav
          ? await _historyFromService(schemeCode)
          : const <NavRecord>[];
      final text = await _navAll();
      if (text == null) return null;

      final lines = text.split('\n');
      String currentFundHouse = '';

      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;

        // Header detection for Fund House
        if (!trimmed.contains(';') &&
            trimmed.toLowerCase().contains('mutual fund')) {
          currentFundHouse = trimmed;
          continue;
        }

        if (trimmed.startsWith('$schemeCode;')) {
          final parts = trimmed.split(';');
          if (parts.length >= 8) {
            final name = parts[3].trim();
            final isin = parts[1].trim() != '-' ? parts[1].trim() : null;
            final navStr = parts[6].trim();
            final dateStr = parts[7].trim();

            final navRecord = NavRecord(
              date: NavRecord.parseNavDate(dateStr),
              navMicroPaise: FinancialPrecision.navStringToMicroPaise(navStr),
              rawNav: navStr,
            );

            return MutualFundSchemeDetail(
              schemeCode: schemeCode,
              schemeName: name,
              fundHouse: currentFundHouse.isNotEmpty ? currentFundHouse : null,
              isin: isin,
              planType: MutualFundSearchResult.detectPlanType(name),
              optionType: MutualFundSearchResult.detectOptionType(name),
              latestNav: navRecord,
              navHistory: past.length > 1 ? past : [navRecord],
            );
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Asks the price service first; AMFI's whole file is downloaded only when
  /// that has no NAV for the scheme or an old one.
  @override
  Future<NavRecord?> getLatestNav(int schemeCode) async {
    final mine = await _fromService(schemeCode);
    if (mine != null && !mine.date.isBefore(NavSyncService.expectedNavDate())) {
      return mine;
    }
    final theirs = (await getSchemeDetails(schemeCode))?.latestNav;
    if (theirs == null) return mine;
    return mine != null && mine.date.isAfter(theirs.date) ? mine : theirs;
  }

  /// Past NAVs, newest first, as far back as the service has loaded them.
  Future<List<NavRecord>> _historyFromService(int schemeCode) async {
    try {
      final r = await _api?.get<dynamic>('/mf/history',
          queryParameters: {'code': '$schemeCode'});
      return [
        for (final row in (r?.data as List?) ?? const <dynamic>[])
          NavRecord(
            date: DateTime.parse((row as Map)['date'] as String),
            navMicroPaise:
                FinancialPrecision.navStringToMicroPaise(row['nav'] as String),
            rawNav: row['nav'] as String,
          )
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<NavRecord?> _fromService(int schemeCode) async {
    try {
      final r = await _api?.get<dynamic>('/mf/latest',
          queryParameters: {'codes': '$schemeCode'});
      final row = (r?.data as List?)?.firstOrNull as Map?;
      if (row == null) return null;
      final nav = row['nav'] as String;
      return NavRecord(
        date: DateTime.parse(row['date'] as String),
        navMicroPaise: FinancialPrecision.navStringToMicroPaise(nav),
        rawNav: nav,
      );
    } catch (_) {
      return null; // not deployed, offline or an unexpected answer
    }
  }
}
