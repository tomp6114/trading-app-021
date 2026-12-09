import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Exception thrown when persisting versioned JSON data fails.
class StorageWriteException implements Exception {
  const StorageWriteException(this.message);

  final String message;

  @override
  String toString() => 'StorageWriteException: $message';
}

/// Abstract versioned JSON persistence contract for local repositories.
abstract interface class VersionedJsonStorage {
  /// Loads and decodes [key] for [expectedVersion], returning [fallback] if missing or corrupt.
  T load<T>({
    required String key,
    required int expectedVersion,
    required T Function(Map<String, dynamic> data) fromJson,
    required T Function() fallback,
  });

  /// Persists [data] under [key] tagged with [version], throwing [StorageWriteException] on failure.
  Future<void> save({
    required String key,
    required int version,
    required Map<String, dynamic> data,
  });
}

/// Thin `SharedPreferences` implementation of [VersionedJsonStorage].
class SharedPreferencesJsonStorage implements VersionedJsonStorage {
  SharedPreferencesJsonStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  T load<T>({
    required String key,
    required int expectedVersion,
    required T Function(Map<String, dynamic> data) fromJson,
    required T Function() fallback,
  }) {
    final raw = _preferences.getString(key);
    if (raw == null || raw.isEmpty) {
      return fallback();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return fallback();
      }
      final version = decoded['version'];
      final data = decoded['data'];
      if (version is! int || version != expectedVersion) {
        return fallback();
      }
      if (data is! Map<String, dynamic>) {
        return fallback();
      }
      return fromJson(data);
    } catch (_) {
      return fallback();
    }
  }

  @override
  Future<void> save({
    required String key,
    required int version,
    required Map<String, dynamic> data,
  }) async {
    final payload = jsonEncode(<String, dynamic>{
      'version': version,
      'data': data,
    });
    final ok = await _preferences.setString(key, payload);
    if (!ok) {
      throw StorageWriteException('Failed to write key "$key"');
    }
  }
}
