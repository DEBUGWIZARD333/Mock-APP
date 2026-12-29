import '../utilities/calendar_date.dart';

class PeriodSummary {
  const PeriodSummary({
    required this.completedDays,
    required this.missedDays,
    required this.pendingDays,
    required this.consistency,
  });

  factory PeriodSummary.calculate({
    required Iterable<DateTime> completionDates,
    required DateTime startDate,
    required int dayCount,
    required DateTime today,
  }) {
    final completed = completionDates.map(CalendarDate.fromDateTime).toSet();
    final firstDay = CalendarDate.fromDateTime(startDate);
    final localToday = CalendarDate.fromDateTime(today);
    var completedDays = 0;
    var missedDays = 0;
    var elapsedDays = 0;

    for (var offset = 0; offset < dayCount; offset++) {
      final date = firstDay.add(Duration(days: offset));
      if (completed.contains(date)) {
        completedDays++;
        elapsedDays++;
      }
      if (date.isBefore(localToday)) {
        if (!completed.contains(date)) {
          elapsedDays++;
          missedDays++;
        }
      }
    }

    return PeriodSummary(
      completedDays: completedDays,
      missedDays: missedDays,
      pendingDays: dayCount - completedDays - missedDays,
      consistency: elapsedDays == 0 ? 0 : completedDays / elapsedDays,
    );
  }

  final int completedDays;
  final int missedDays;
  final int pendingDays;
  final double consistency;
}
