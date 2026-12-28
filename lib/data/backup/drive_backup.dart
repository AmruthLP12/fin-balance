import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

/// Web client id of the Google Cloud project, passed at build time:
///   --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
const _serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

/// One backup file kept in the user's Google Drive.
class DriveBackupFile {
  DriveBackupFile(this.id, this.name, this.created, this.size);
  final String id;
  final String name;
  final DateTime created;
  final int size;
}

/// Backups in the app's own hidden Drive folder (the `drive.appdata` scope):
/// the app sees only the files it made, never the rest of the user's Drive.
class DriveBackup {
  DriveBackup(
      {Dio? dio,
      Future<Map<String, String>?> Function(bool)? headers,
      this.prompt = false})
      : _dio = dio ?? Dio(),
        _headers = headers ?? _googleHeaders;

  final Dio _dio;

  /// True when the user just tapped something: Google may then ask them to
  /// pick an account. Automatic backups never ask.
  final bool prompt;
  final Future<Map<String, String>?> Function(bool prompt) _headers;

  static const _scope = 'https://www.googleapis.com/auth/drive.appdata';
  static const _api = 'https://www.googleapis.com/drive/v3';
  static const keep = 5; // newest backups kept in Drive

  // Android only: the web build has no Google Drive backup.
  static bool get configured => !kIsWeb && _serverClientId.isNotEmpty;
  static String? signedInEmail;
  static Future<void>? _ready;

  /// One shared call: the screen asks twice at once (quiet check + sign-in),
  /// and the plugin must be initialised only once.
  static Future<void> _init() => _ready ??=
      GoogleSignIn.instance.initialize(serverClientId: _serverClientId);

  static GoogleSignInAccount? _account; // kept for the whole app run
  static bool _triedQuiet = false;

  static Future<Map<String, String>?> _googleHeaders(bool prompt) async {
    await _init();
    var account = _account;
    if (account == null && !_triedQuiet) {
      _triedQuiet = true; // one quiet try per app run, not one per tap
      account = await GoogleSignIn.instance.attemptLightweightAuthentication();
    }
    if (account == null && prompt) {
      account = await GoogleSignIn.instance.authenticate(scopeHint: [_scope]);
    }
    if (account == null) return null;
    _account = account;
    signedInEmail = account.email;
    return account.authorizationClient
        .authorizationHeaders([_scope], promptIfNecessary: prompt);
  }

  /// Signs in (asks the user) and returns the account email.
  Future<String?> signIn() async {
    await _headers(true);
    return signedInEmail;
  }

  Future<void> signOut() async {
    await _init();
    await GoogleSignIn.instance.signOut();
    _account = null;
    signedInEmail = null;
  }

  Future<Options> _opts({ResponseType? type}) async {
    final h = await _headers(prompt);
    if (h == null) throw StateError('Sign in with Google first.');
    return Options(headers: h, responseType: type);
  }

  Future<List<DriveBackupFile>> list() async {
    final r = await _dio.get<Map<String, dynamic>>('$_api/files',
        queryParameters: {
          'spaces': 'appDataFolder',
          'orderBy': 'createdTime desc',
          'pageSize': 50,
          'fields': 'files(id,name,createdTime,size)',
        },
        options: await _opts());
    return [
      for (final f in (r.data?['files'] as List? ?? const []))
        DriveBackupFile(
            f['id'] as String,
            f['name'] as String,
            DateTime.parse(f['createdTime'] as String).toLocal(),
            int.tryParse('${f['size']}') ?? 0)
    ];
  }

  /// Uploads [bytes], then removes all but the newest [keep] backups.
  Future<void> upload(String name, Uint8List bytes) async {
    final opts = await _opts();
    final made = await _dio.post<Map<String, dynamic>>('$_api/files',
        data: {
          'name': name,
          'parents': ['appDataFolder']
        },
        options: opts);
    final id = made.data!['id'] as String;
    await _dio.patch<void>(
        'https://www.googleapis.com/upload/drive/v3/files/$id',
        queryParameters: {'uploadType': 'media'},
        data: Stream.fromIterable([bytes]),
        options: Options(headers: {
          ...opts.headers!,
          'Content-Type': 'application/json',
          'Content-Length': bytes.length,
        }));
    final all = await list();
    for (final old in all.skip(keep)) {
      await _dio.delete<void>('$_api/files/${old.id}', options: await _opts());
    }
  }

  Future<Uint8List> download(String id) async {
    final r = await _dio.get<List<int>>('$_api/files/$id',
        queryParameters: {'alt': 'media'},
        options: await _opts(type: ResponseType.bytes));
    return Uint8List.fromList(r.data!);
  }
}
