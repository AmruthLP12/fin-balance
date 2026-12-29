import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:finbalance/data/nav/nav_sync_service.dart';
import 'package:finbalance/data/nps/nps_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers requests from a map of path -> JSON (or a status code); records the paths.
class _Fake implements HttpClientAdapter {
  _Fake(this.routes);
  final Map<String, Object> routes; // path -> body, or int status
  final calls = <String>[];

  @override
  Future<ResponseBody> fetch(
      RequestOptions o, Stream<List<int>>? body, Future<void>? cancel) async {
    calls.add(o.path);
    final r = routes[o.path];
    if (r == null || r is int) {
      return ResponseBody.fromString('err', r is int ? r : 404);
    }
    return ResponseBody.fromString(jsonEncode(r), 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Fake f) =>
    Dio(BaseOptions(baseUrl: 'https://x'))..httpClientAdapter = f;

void main() {
  final npsnav = {
    '/historical/SM1': {
      'data': [
        {'date': '11-12-2026', 'nav': 50.0},
        {'date': '10-12-2026', 'nav': 49.0},
      ]
    },
    '/schemes': {
      'data': [
        ['SM1', 'Scheme one']
      ]
    },
    '/latest-min': {
      'data': [
        ['SM1', 50.0]
      ]
    },
  };

  test('both are asked and the newer NAV wins: ours here', () async {
    final fresh = NavSyncService.expectedNavDate();
    final ours = _Fake({
      '/nps/latest': [
        {
          'code': 'SM1',
          'date': fresh.toIso8601String().substring(0, 10),
          'nav': 52.5,
          'prevNav': 50.0
        }
      ],
    });
    final theirs = _Fake(npsnav);
    final c = NpsNavClient(dio: _dio(theirs), api: _dio(ours));
    final d = (await c.lastTwo('SM1'))!;
    expect(d.latest, 52500000);
    expect(d.prev, 50000000);
    expect(d.date, fresh);
    expect(theirs.calls, ['/historical/SM1']);
  });

  test('an old NAV from our service is replaced by a newer npsnav one',
      () async {
    final ours = _Fake({
      '/nps/latest': [
        {'code': 'SM1', 'date': '2026-12-01', 'nav': 45.0, 'prevNav': 44.0}
      ],
    });
    final c = NpsNavClient(dio: _dio(_Fake(npsnav)), api: _dio(ours));
    final d = (await c.lastTwo('SM1'))!;
    expect(d.latest, 50000000);
    expect(d.date, DateTime(2026, 12, 11));
  });

  test('falls back to npsnav when our service errors or has nothing', () async {
    for (final routes in [
      <String, Object>{'/nps/latest': 500},
      <String, Object>{'/nps/latest': <dynamic>[]},
    ]) {
      final theirs = _Fake(npsnav);
      final c = NpsNavClient(dio: _dio(theirs), api: _dio(_Fake(routes)));
      final d = (await c.lastTwo('SM1'))!;
      expect(d.latest, 50000000);
      expect(d.date, DateTime(2026, 12, 11));
      expect(theirs.calls, ['/historical/SM1']);
    }
  });

  test('works with no service configured (npsnav only)', () async {
    final theirs = _Fake(npsnav);
    final c = NpsNavClient(dio: _dio(theirs), api: null);
    // api null in the constructor falls to the build-time setting, which is unset in tests
    final list = await c.schemes();
    expect(list.single.code, 'SM1');
    expect(list.single.navMicro, 50000000);
  });

  test('scheme list and NAV on a date come from our service', () async {
    final ours = _Fake({
      '/nps/schemes': [
        {'code': 'SM1', 'name': 'Scheme one'}
      ],
      '/nps/latest': [
        {'code': 'SM1', 'date': '2026-12-14', 'nav': 52.5, 'prevNav': 50.0}
      ],
      '/nps/history': [
        {'date': '2026-12-11', 'nav': 50.0, 'source': 'official'}
      ],
    });
    final theirs = _Fake(npsnav);
    final c = NpsNavClient(dio: _dio(theirs), api: _dio(ours));
    final list = await c.schemes();
    expect(list.single.navMicro, 52500000);
    // ours and npsnav both end on the 11th: ours is kept
    expect(await c.navOn('SM1', DateTime(2026, 12, 12)), 50000000);
    expect(theirs.calls, ['/historical/SM1']);
  });

  test('lastSource says who answered the scheme list', () async {
    final ours = _Fake({
      '/nps/schemes': [
        {'code': 'SM1', 'name': 'Scheme one'}
      ],
      '/nps/latest': [
        {'code': 'SM1', 'date': '2026-12-14', 'nav': 52.5, 'prevNav': 50.0}
      ],
    });
    var c = NpsNavClient(dio: _dio(_Fake(npsnav)), api: _dio(ours));
    await c.schemes();
    expect(c.lastSource, 'service');

    c = NpsNavClient(
        dio: _dio(_Fake(npsnav)), api: _dio(_Fake({'/nps/schemes': 500})));
    await c.schemes();
    expect(c.lastSource, 'npsnav'); // service configured but failed

    c = NpsNavClient(dio: _dio(_Fake(npsnav)), api: null);
    await c.schemes();
    expect(c.lastSource, 'npsnav-unset'); // no service in this build
  });

  test('a NAV far older than the date is a gap in our data: npsnav answers',
      () async {
    // our database only has 1 Dec; the contribution is dated 12 Dec
    final ours = _Fake({
      '/nps/history': [
        {'date': '2026-11-20', 'nav': 40.0, 'source': 'trust'}
      ],
    });
    final c = NpsNavClient(dio: _dio(_Fake(npsnav)), api: _dio(ours));
    expect(await c.navOn('SM1', DateTime(2026, 12, 12)), 50000000);
    // within a few days (weekend or holiday) our answer is used
    expect(await c.navOn('SM1', DateTime(2026, 11, 22)), 40000000);
  });

  test(
      'before a backfilled scheme existed: answered by our service, npsnav not asked',
      () async {
    final ours = _Fake({
      '/nps/history': <dynamic>[],
      '/nps/first': {'date': '2026-06-10', 'backfilled': true},
    });
    final theirs = _Fake(npsnav);
    final c = NpsNavClient(dio: _dio(theirs), api: _dio(ours));
    expect(await c.navOn('SM1', DateTime(2012, 12, 1)), isNull);
    expect(theirs.calls, isEmpty);

    // not backfilled yet: npsnav is asked as before
    final c2 = NpsNavClient(
        dio: _dio(theirs),
        api: _dio(_Fake({
          '/nps/history': <dynamic>[],
          '/nps/first': {'date': '2026-06-10', 'backfilled': false},
        })));
    expect(await c2.navOn('SM1', DateTime(2026, 12, 12)), 50000000);
    expect(theirs.calls, ['/historical/SM1']);
  });
}
