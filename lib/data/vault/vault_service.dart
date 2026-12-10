import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class VaultEntry {
  VaultEntry({
    required this.id,
    required this.name,
    this.category = 'Other',
    this.url = '',
    this.username = '',
    this.password = '',
    this.notes = '',
  });

  final String id;
  String name, category, url, username, password, notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'url': url,
        'username': username,
        'password': password,
        'notes': notes,
      };

  factory VaultEntry.fromJson(Map<String, dynamic> j) => VaultEntry(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        category: j['category'] as String? ?? 'Other',
        url: j['url'] as String? ?? '',
        username: j['username'] as String? ?? '',
        password: j['password'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
      );
}

/// Logins kept in one AES-256-GCM file, apart from the database (so it is
/// never part of a backup export). The key lives in the Android Keystore.
class VaultService {
  VaultService({Future<File>? file, Future<List<int>> Function()? key})
      : _file = file ?? _defaultFile(),
        _key = key ?? _keystoreKey;

  final Future<File> _file;
  final Future<List<int>> Function() _key;
  static final _aes = AesGcm.with256bits();

  static Future<File> _defaultFile() async => File(
      p.join((await getApplicationSupportDirectory()).path, 'vault.enc'));

  static Future<List<int>> _keystoreKey() async {
    const store = FlutterSecureStorage();
    var k = await store.read(key: 'vault_key');
    if (k == null) {
      k = base64.encode(await (await _aes.newSecretKey()).extractBytes());
      await store.write(key: 'vault_key', value: k);
    }
    return base64.decode(k);
  }

  Future<List<VaultEntry>> load() async {
    final f = await _file;
    if (!await f.exists()) return [];
    final box = SecretBox.fromConcatenation(await f.readAsBytes(),
        nonceLength: 12, macLength: 16);
    final plain = await _aes.decrypt(box, secretKey: SecretKey(await _key()));
    return (jsonDecode(utf8.decode(plain)) as List)
        .map((e) => VaultEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(List<VaultEntry> entries) async {
    final box = await _aes.encrypt(
        utf8.encode(jsonEncode(entries.map((e) => e.toJson()).toList())),
        secretKey: SecretKey(await _key()));
    await (await _file).writeAsBytes(box.concatenation(), flush: true);
  }

  /// Fingerprint / face, falling back to the phone's PIN or pattern.
  static Future<bool> unlock() async {
    final auth = LocalAuthentication();
    if (!await auth.isDeviceSupported()) return false;
    try {
      return await auth.authenticate(
          localizedReason: 'Unlock your saved logins');
    } on LocalAuthException {
      return false;
    }
  }

  /// Blocks screenshots, recording and the recent-apps preview (Android).
  static Future<void> secureScreen(bool on) async {
    try {
      await const MethodChannel('finbalance/secure').invokeMethod('set', on);
    } on MissingPluginException {
      // not Android / tests
    }
  }
}
