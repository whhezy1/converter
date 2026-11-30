/// Thin JSON storage layer over shared_preferences.
///
/// Mirrors the localStorage usage in the web app. Every read/write is guarded
/// so the UI still runs when the platform plugin is unavailable (e.g. widget
/// tests, private mode).
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class JsonStorage {
  Future<Object?> read(String key);
  Future<void> write(String key, Object value);
  Future<void> remove(String key);
}

class PreferencesJsonStorage implements JsonStorage {
  PreferencesJsonStorage({this.prefs});

  SharedPreferences? prefs;

  Future<SharedPreferences> _instance() async {
    final existing = prefs;
    if (existing != null) return existing;
    final loaded = await SharedPreferences.getInstance();
    prefs = loaded;
    return loaded;
  }

  @override
  Future<Object?> read(String key) async {
    try {
      final raw = (await _instance()).getString(key);
      if (raw == null) return null;
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, Object value) async {
    try {
      await (await _instance()).setString(key, jsonEncode(value));
    } catch (_) {
      // Non-fatal: the app must never dead-end because storage is full.
    }
  }

  @override
  Future<void> remove(String key) async {
    try {
      await (await _instance()).remove(key);
    } catch (_) {
      // Non-fatal.
    }
  }
}

final jsonStorageProvider = Provider<JsonStorage>((ref) => PreferencesJsonStorage());
