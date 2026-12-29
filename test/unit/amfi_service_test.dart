import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:finbalance/data/nav/amfi_provider.dart';
import 'package:finbalance/data/nav/nav_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fake implements HttpClientAdapter {
  _Fake(this.body);
  final String body;
  var calls = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? requestStream,
      Future<void>? cancelFuture) async {
    calls++;
    return ResponseBody.fromString(body, 200, headers: {
      Headers.contentTypeHeader: [
        body.startsWith('[') ? 'application/json' : 'text/plain'
      ]
    });
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Fake f) =>
    Dio(BaseOptions(baseUrl: 'https://x'))..httpClientAdapter = f;

String _service(DateTime d) => jsonEncode([
      {'code': 1, 'date': d.toIso8601String().substring(0, 10), 'nav': '12.5'}
    ]);

void main() {
  const file = '1;-;-;Fund;Direct;Growth;20.0;28-Dec-2030';

  test('a current NAV from the service saves the AMFI download', () async {
    final amfi = _Fake(file);
    final p = AmfiProvider(
        dio: _dio(amfi),
        api: _dio(_Fake(_service(NavSyncService.expectedNavDate()))));
    expect((await p.getLatestNav(1))!.rawNav, '12.5');
    expect(amfi.calls, 0);
  });

  test('an old or missing NAV from the service falls back to the file',
      () async {
    for (final answer in [_service(DateTime(2020)), '[]']) {
      final p = AmfiProvider(dio: _dio(_Fake(file)), api: _dio(_Fake(answer)));
      expect((await p.getLatestNav(1))!.rawNav, '20.0');
    }
  });

  test('history comes from the service when it has it', () async {
    final p = AmfiProvider(
        dio: _dio(_Fake(file)),
        api: _dio(_Fake(jsonEncode([
          {'date': '2026-12-28', 'nav': '12.5'},
          {'date': '2026-12-24', 'nav': '12.0'},
        ]))));
    final d = await p.getSchemeDetails(1, includeHistoricalNav: true);
    expect(d!.navHistory.map((r) => r.rawNav), ['12.5', '12.0']);
  });
}
