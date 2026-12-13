import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/history_entry.dart';

/// Stores calculation history locally as JSON (newest first).
class HistoryRepository {
  HistoryRepository(this._prefs);

  static const String _key = 'alannah.history.v1';
  static const int maxEntries = 200;

  final SharedPreferences _prefs;

  List<HistoryEntry> load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <HistoryEntry>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <HistoryEntry>[];
      return decoded
          .map(HistoryEntry.fromJson)
          .whereType<HistoryEntry>()
          .take(maxEntries)
          .toList();
    } catch (_) {
      return <HistoryEntry>[];
    }
  }

  Future<void> save(List<HistoryEntry> entries) => _prefs.setString(
        _key,
        jsonEncode(entries.take(maxEntries).map((e) => e.toJson()).toList()),
      );

  Future<void> clear() => _prefs.remove(_key);
}
