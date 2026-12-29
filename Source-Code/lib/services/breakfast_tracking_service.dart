import 'package:shared_preferences/shared_preferences.dart';

import '../models/breakfast_entry.dart';
import '../utilities/calendar_date.dart';

class BreakfastTrackingService {
  static const _entriesKey = 'breakfastEntries';

  Future<List<BreakfastEntry>> getAllEntries() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final rawEntries = preferences.getStringList(_entriesKey) ?? const [];
      final entries = rawEntries.map(_decodeEntry).toList()
        ..sort((left, right) => left.date.compareTo(right.date));
      return entries;
    } on FormatException {
      throw const BreakfastTrackingException(
        'Saved breakfast history is damaged and could not be read.',
      );
    }
  }

  Future<BreakfastEntryPage> getHistoryPage({
    BreakfastEntryCursor? after,
    int pageSize = 20,
  }) async {
    if (pageSize < 1 || pageSize > 100) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be from 1 to 100.');
    }

    final entries = await getAllEntries()
      ..sort((left, right) => right.date.compareTo(left.date));
    final remaining = after == null
        ? entries
        : entries
            .where(
              (entry) =>
                  CalendarDate.key(entry.date).compareTo(after.lastDateKey) < 0,
            )
            .toList(growable: false);
    final page = remaining.take(pageSize).toList(growable: false);
    final hasMore = remaining.length > pageSize;
    return BreakfastEntryPage(
      entries: page,
      nextCursor: hasMore && page.isNotEmpty
          ? BreakfastEntryCursor(CalendarDate.key(page.last.date))
          : null,
    );
  }

  Future<List<BreakfastEntry>> getCurrentWeekEntries() async {
    final today = CalendarDate.fromDateTime(DateTime.now());
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    return (await getAllEntries())
        .where(
          (entry) =>
              !entry.date.isBefore(weekStart) && !entry.date.isAfter(today),
        )
        .toList(growable: false);
  }

  Future<BreakfastTrackingResult> markCompletedToday() async {
    final today = CalendarDate.fromDateTime(DateTime.now());
    final entries = await getAllEntries();
    for (final entry in entries) {
      if (CalendarDate.fromDateTime(entry.date) == today) {
        return BreakfastTrackingResult(entry: entry, created: false);
      }
    }

    final entry = BreakfastEntry(
      userId: 'local',
      date: today,
      completedAt: DateTime.now(),
    );
    entries.add(entry);
    await _saveEntries(entries);
    return BreakfastTrackingResult(entry: entry, created: true);
  }

  Future<void> _saveEntries(List<BreakfastEntry> entries) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setStringList(
      _entriesKey,
      entries.map(_encodeEntry).toList(growable: false),
    );
    if (!saved) {
      throw const BreakfastTrackingException(
        'Breakfast history could not be saved on this device.',
      );
    }
  }

  String _encodeEntry(BreakfastEntry entry) =>
      '${CalendarDate.key(entry.date)}|${entry.completedAt.toIso8601String()}';

  BreakfastEntry _decodeEntry(String value) {
    final separator = value.indexOf('|');
    if (separator < 0) {
      throw const FormatException('Invalid saved breakfast entry.');
    }
    final date = CalendarDate.parseKey(value.substring(0, separator));
    final completedAt = DateTime.tryParse(value.substring(separator + 1));
    if (date == null || completedAt == null) {
      throw const FormatException('Invalid saved breakfast entry.');
    }
    return BreakfastEntry(
      userId: 'local',
      date: date,
      completedAt: completedAt,
    );
  }
}

class BreakfastTrackingResult {
  const BreakfastTrackingResult({required this.entry, required this.created});

  final BreakfastEntry entry;
  final bool created;
}

class BreakfastEntryCursor {
  const BreakfastEntryCursor(this.lastDateKey);

  final String lastDateKey;
}

class BreakfastEntryPage {
  const BreakfastEntryPage({required this.entries, required this.nextCursor});

  final List<BreakfastEntry> entries;
  final BreakfastEntryCursor? nextCursor;
}

class BreakfastTrackingException implements Exception {
  const BreakfastTrackingException(this.message);

  final String message;

  @override
  String toString() => message;
}
