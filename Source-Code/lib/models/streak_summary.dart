import '../utilities/calendar_date.dart';

class StreakSummary {
  const StreakSummary({
    required this.current,
    required this.longest,
    required this.totalCompletedDays,
  });

  factory StreakSummary.fromCompletionDates(
    Iterable<DateTime> completionDates, {
    required DateTime today,
  }) {
    final dates = completionDates
        .map(CalendarDate.fromDateTime)
        .toSet()
        .toList()
      ..sort();
    final completed = dates.toSet();
    final localToday = CalendarDate.fromDateTime(today);
    var currentStreak = 0;
    var currentDate = completed.contains(localToday)
        ? localToday
        : localToday.subtract(const Duration(days: 1));

    while (completed.contains(currentDate)) {
      currentStreak++;
      currentDate = currentDate.subtract(const Duration(days: 1));
    }

    var longestStreak = 0;
    var runningStreak = 0;
    DateTime? previousDate;
    for (final date in dates) {
      runningStreak = previousDate != null &&
              date.difference(previousDate).inDays == 1
          ? runningStreak + 1
          : 1;
      if (runningStreak > longestStreak) {
        longestStreak = runningStreak;
      }
      previousDate = date;
    }

    return StreakSummary(
      current: currentStreak,
      longest: longestStreak,
      totalCompletedDays: dates.length,
    );
  }

  final int current;
  final int longest;
  final int totalCompletedDays;
}
