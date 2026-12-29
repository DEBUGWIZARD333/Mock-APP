enum DailyBreakfastStatus {
  completed,
  missed,
  pending,
}

class Habit {
  const Habit({
    required this.name,
    required this.currentStreak,
    required this.completedToday,
    this.longestStreak = 0,
    this.totalCompletedDays = 0,
    this.weeklyCompletionDays = const [],
    this.completedDates = const [],
  });

  final String name;
  final int currentStreak;
  final bool completedToday;
  final int longestStreak;
  final int totalCompletedDays;
  final List<bool> weeklyCompletionDays;
  final List<DateTime> completedDates;

  DailyBreakfastStatus statusForDate(
    DateTime date, {
    DateTime? today,
  }) {
    final target = _dateOnly(date);
    final localToday = _dateOnly(today ?? DateTime.now());

    if (completedDates.any(
      (completedDate) => _dateOnly(completedDate) == target,
    )) {
      return DailyBreakfastStatus.completed;
    }
    if (target.isBefore(localToday)) {
      return DailyBreakfastStatus.missed;
    }
    return DailyBreakfastStatus.pending;
  }

  int get weeklyCompletionCount =>
      weeklyCompletionDays.where((completed) => completed).length;

  double get weeklyCompletionRate => weeklyCompletionDays.isEmpty
      ? 0.0
      : weeklyCompletionCount / weeklyCompletionDays.length;

  DateTime _dateOnly(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
}
