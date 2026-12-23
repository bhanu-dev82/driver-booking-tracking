import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/api/api_client.dart';
import 'driver_session.dart';

final sessionStorageProvider = Provider<SessionStorage>(
  (ref) => const SessionStorage(FlutterSecureStorage()),
);

/// Keeps the session encrypted on the phone, so the driver stays signed in.
class SessionStorage {
  const SessionStorage(this._storage);

  static const _key = 'driver_session';

  final FlutterSecureStorage _storage;

  Future<DriverSession?> read() async {
    try {
      final text = await _storage.read(key: _key);
      return text == null
          ? null
          : DriverSession.fromJson(jsonDecode(text) as Json);
    } on Object {
      // Unreadable, for example after a restore to a new phone. Signing in again fixes it.
      return null;
    }
  }

  Future<void> write(DriverSession session) =>
      _storage.write(key: _key, value: jsonEncode(session.toJson()));

  Future<void> clear() => _storage.delete(key: _key);
}
