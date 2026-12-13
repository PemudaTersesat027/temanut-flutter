import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredSession {
  const StoredSession({required this.token, required this.user});

  final String token;
  final Map<String, dynamic> user;
}

/// Persists the bearer token and the cached user payload.
///
/// Keys mirror the web app so a future migration can reuse the same values.
class SessionStorage {
  SessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'temanut.auth.token';
  static const _userKey = 'temanut.auth.user';

  final FlutterSecureStorage _storage;

  String? _token;
  Map<String, dynamic>? _user;

  String? get token => _token;
  Map<String, dynamic>? get user => _user;

  Future<StoredSession?> restore() async {
    final values = await Future.wait([
      _storage.read(key: _tokenKey),
      _storage.read(key: _userKey),
    ]);

    final token = values[0];
    final userJson = values[1];

    if (token == null || token.isEmpty || userJson == null) {
      return null;
    }

    try {
      final decoded = jsonDecode(userJson);
      if (decoded is! Map) {
        throw const FormatException('Invalid saved user.');
      }

      final user = Map<String, dynamic>.from(decoded);
      _token = token;
      _user = user;

      return StoredSession(token: token, user: user);
    } on FormatException {
      await clear();
      return null;
    }
  }

  Future<void> save({
    required String token,
    required Map<String, dynamic> user,
  }) async {
    await _storage.write(key: _tokenKey, value: token);

    try {
      await _storage.write(key: _userKey, value: jsonEncode(user));
    } catch (_) {
      await _storage.delete(key: _tokenKey);
      rethrow;
    }

    _token = token;
    _user = user;
  }

  Future<void> saveUser(Map<String, dynamic> user) async {
    await _storage.write(key: _userKey, value: jsonEncode(user));
    _user = user;
  }

  Future<void> clear() async {
    _token = null;
    _user = null;

    await Future.wait([
      _storage.delete(key: _tokenKey),
      _storage.delete(key: _userKey),
    ]);
  }
}
