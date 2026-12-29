import 'package:flutter/foundation.dart';

import '../models/habit.dart';

class HabitProvider extends ChangeNotifier {
  final Set<DateTime> _completionDates = {};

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

  void markBreakfastComplete() {
    final today = _dateOnly(DateTime.now());
    if (!_completionDates.add(today)) {
      return;
    }

    notifyListeners();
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
