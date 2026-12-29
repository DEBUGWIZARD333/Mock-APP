import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

abstract final class LocalDataStore {
  static Future<List<Map<String, dynamic>>> readList(String key) async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(key);
    if (value == null || value.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(value);
    if (decoded is! List) {
      throw const FormatException('Saved local data is not a list.');
    }
    return decoded
        .map((item) {
          if (item is! Map) {
            throw const FormatException(
              'Saved local data has an invalid item.',
            );
          }
          return Map<String, dynamic>.from(item);
        })
        .toList(growable: true);
  }

  static Future<void> writeList(
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(key, jsonEncode(items));
    if (!saved) {
      throw StateError('Local data could not be saved.');
    }
  }

  static Future<Map<String, dynamic>> readMap(String key) async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(key);
    if (value == null || value.isEmpty) {
      return {};
    }

    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('Saved local data is not an object.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  static Future<void> writeMap(String key, Map<String, dynamic> value) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(key, jsonEncode(value));
    if (!saved) {
      throw StateError('Local data could not be saved.');
    }
  }

  static Future<void> remove(String key) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(key);
  }
}
