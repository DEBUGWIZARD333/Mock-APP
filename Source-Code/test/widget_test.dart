import 'package:breakfast_habit_streak/app.dart';
import 'package:breakfast_habit_streak/models/achievement.dart';
import 'package:breakfast_habit_streak/models/habit.dart';
import 'package:breakfast_habit_streak/models/notification_preferences.dart';
import 'package:breakfast_habit_streak/models/period_summary.dart';
import 'package:breakfast_habit_streak/models/streak_summary.dart';
import 'package:breakfast_habit_streak/services/breakfast_tracking_service.dart';
import 'package:breakfast_habit_streak/widgets/main_navigation_scaffold.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('calculates streaks by local calendar day across DST boundaries', () {
    final summary = StreakSummary.fromCompletionDates([
      DateTime(2024, 3, 9, 23, 45),
      DateTime.utc(2024, 3, 10),
      DateTime(2024, 3, 11, 5),
      DateTime.utc(2024, 3, 11),
    ], today: DateTime(2024, 3, 11, 23, 59));

    expect(summary.current, 3);
    expect(summary.longest, 3);
    expect(summary.totalCompletedDays, 3);
  });

  test('summarizes completed, missed, and pending days', () {
    final summary = PeriodSummary.calculate(
      completionDates: [DateTime(2026, 12, 1), DateTime(2026, 12, 3)],
      startDate: DateTime(2026, 12, 1),
      dayCount: 31,
      today: DateTime(2026, 12, 4),
    );

    expect(summary.completedDays, 2);
    expect(summary.missedDays, 1);
    expect(summary.pendingDays, 28);
    expect(summary.consistency, closeTo(2 / 3, 0.001));
  });

  test('loads valid notification preferences without enabling by default', () {
    final preferences = NotificationPreferences.fromJson({
      'enabled': true,
      'reminderMinutesSinceMidnight': 7 * 60 + 30,
      'weekdays': [1, 3, 5, 9],
    });

    expect(preferences.enabled, isTrue);
    expect(preferences.reminderTime, '07:30');
    expect(preferences.weekdays, [1, 3, 5]);
    expect(NotificationPreferences.fromJson(null).enabled, isFalse);
    expect(NotificationPreferences.fromJson(preferences.toJson()).weekdays, [
      1,
      3,
      5,
    ]);
  });

  test('resets a streak after a missed day and unlocks milestones', () {
    final summary = StreakSummary.fromCompletionDates([
      DateTime(2024, 3, 9),
      DateTime(2024, 3, 11),
    ], today: DateTime(2024, 3, 11));

    expect(summary.current, 1);
    expect(summary.longest, 1);
    expect(Achievement.nextFor(6)?.days, 7);
    expect(Achievement.nextFor(100), isNull);
    expect(Achievement.milestones.first.isUnlocked(3), isTrue);
  });

  test('classifies status using the local date and completion records', () {
    final today = DateTime(2026, 12, 29);
    final habit = Habit(
      name: 'Eat breakfast',
      currentStreak: 1,
      completedToday: true,
      completedDates: [DateTime.utc(2026, 12, 29)],
    );

    expect(
      habit.statusForDate(today, today: today),
      DailyBreakfastStatus.completed,
    );
    expect(
      habit.statusForDate(DateTime(2026, 12, 28), today: today),
      DailyBreakfastStatus.missed,
    );
    expect(
      habit.statusForDate(DateTime(2026, 12, 30), today: today),
      DailyBreakfastStatus.pending,
    );
    expect(
      Habit(
        name: 'Eat breakfast',
        currentStreak: 0,
        completedToday: false,
      ).statusForDate(today, today: today),
      DailyBreakfastStatus.pending,
    );
  });

  test('persists a completion and does not duplicate the same day', () async {
    final service = BreakfastTrackingService();

    final first = await service.markCompletedToday();
    final repeated = await service.markCompletedToday();
    final entries = await service.getAllEntries();

    expect(first.created, isTrue);
    expect(repeated.created, isFalse);
    expect(entries, hasLength(1));
  });

  test('paginates local history in descending date order', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList('breakfastEntries', [
      '2026-12-01|2026-12-01T08:00:00.000',
      '2026-12-03|2026-12-03T08:00:00.000',
      '2026-12-02|2026-12-02T08:00:00.000',
    ]);
    final service = BreakfastTrackingService();

    final firstPage = await service.getHistoryPage(pageSize: 1);
    final secondPage = await service.getHistoryPage(
      after: firstPage.nextCursor,
      pageSize: 1,
    );

    expect(firstPage.entries.single.date.day, 3);
    expect(secondPage.entries.single.date.day, 2);
    expect(secondPage.nextCursor?.lastDateKey, '2026-12-02');
  });

  testWidgets('starts directly in the offline tracker with navigation', (
    tester,
  ) async {
    await tester.pumpWidget(const BreakfastHabitStreakApp());
    await tester.pumpAndSettle();

    expect(find.text('Breakfast Habit Streak'), findsOneWidget);
    expect(find.byType(MainNavigationScaffold), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Breakfast calendar'), findsOneWidget);
  });
}
