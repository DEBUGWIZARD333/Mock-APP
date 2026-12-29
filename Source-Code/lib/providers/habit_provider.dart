import 'package:flutter/foundation.dart';

import '../models/breakfast_entry.dart';
import '../models/habit.dart';
import '../services/breakfast_tracking_service.dart';

class HabitProvider extends ChangeNotifier {
  HabitProvider({BreakfastTrackingService? trackingService})
      : _trackingService = trackingService ?? BreakfastTrackingService();

  final BreakfastTrackingService _trackingService;
  final Set<DateTime> _completionDates = {};
  BreakfastEntry? _todayEntry;
  bool _isLoadingTodayEntry = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  BreakfastEntry? get todayEntry => _todayEntry;
  bool get isLoadingTodayEntry => _isLoadingTodayEntry;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Habit get breakfastHabit {
    final today = _dateOnly(DateTime.now());
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final weeklyCompletionDays = List<bool>.generate(
      7,
      (index) => _completionDates.contains(
        weekStart.add(Duration(days: index)),
      ),
      growable: false,
    );

    return Habit(
      name: 'Eat breakfast',
      currentStreak: _currentStreak(today),
      completedToday: _completionDates.contains(today),
      longestStreak: _longestStreak,
      weeklyCompletionDays: weeklyCompletionDays,
    );
  }

  Future<void> loadTodayEntry() async {
    if (_isLoadingTodayEntry || _isSubmitting) {
      return;
    }

    _isLoadingTodayEntry = true;
    _errorMessage = null;
    _todayEntry = null;
    _completionDates.clear();
    notifyListeners();

    try {
      _todayEntry = await _trackingService.getTodayEntry();
      final entry = _todayEntry;
      if (entry != null) {
        _completionDates.add(_dateOnly(entry.date));
      }
    } on BreakfastTrackingException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isLoadingTodayEntry = false;
      notifyListeners();
    }
  }

  Future<void> markBreakfastComplete() async {
    if (_isLoadingTodayEntry || _isSubmitting || _todayEntry != null) {
      return;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _trackingService.markCompletedToday();
      _todayEntry = result.entry;
      _completionDates.add(_dateOnly(result.entry.date));
    } on BreakfastTrackingException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  int _currentStreak(DateTime today) {
    var date = _completionDates.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));
    var streak = 0;

    while (_completionDates.contains(date)) {
      streak++;
      date = date.subtract(const Duration(days: 1));
    }

    return streak;
  }

  int get _longestStreak {
    final dates = _completionDates.toList()..sort();
    var longest = 0;
    var current = 0;
    DateTime? previous;

    for (final date in dates) {
      current = previous != null &&
              date.difference(previous).inDays == 1
          ? current + 1
          : 1;
      if (current > longest) {
        longest = current;
      }
      previous = date;
    }

    return longest;
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
}
