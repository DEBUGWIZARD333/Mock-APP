import 'package:breakfast_habit_streak/app.dart';
import 'package:breakfast_habit_streak/models/achievement.dart';
import 'package:breakfast_habit_streak/models/breakfast_entry.dart';
import 'package:breakfast_habit_streak/models/habit.dart';
import 'package:breakfast_habit_streak/models/notification_preferences.dart';
import 'package:breakfast_habit_streak/models/onboarding_preferences.dart';
import 'package:breakfast_habit_streak/models/period_summary.dart';
import 'package:breakfast_habit_streak/models/streak_summary.dart';
import 'package:breakfast_habit_streak/providers/habit_provider.dart';
import 'package:breakfast_habit_streak/screens/home_screen.dart';
import 'package:breakfast_habit_streak/screens/register_screen.dart';
import 'package:breakfast_habit_streak/services/auth_service.dart';
import 'package:breakfast_habit_streak/services/breakfast_tracking_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('calculates streaks by calendar day across DST boundaries', () {
    final summary = StreakSummary.fromCompletionDates(
      [
        DateTime(2024, 3, 9, 23, 45),
        DateTime.utc(2024, 3, 10),
        DateTime(2024, 3, 11, 5),
        DateTime.utc(2024, 3, 11),
      ],
      today: DateTime(2024, 3, 11, 23, 59),
    );

    expect(summary.current, 3);
    expect(summary.longest, 3);
    expect(summary.totalCompletedDays, 3);
  });

  test('summarizes elapsed, missed, completed, and pending days', () {
    final summary = PeriodSummary.calculate(
      completionDates: [DateTime(2026, 12, 1), DateTime(2026, 12, 2)],
      startDate: DateTime(2026, 12, 1),
      dayCount: 31,
      today: DateTime(2026, 12, 3),
    );

    expect(summary.completedDays, 2);
    expect(summary.missedDays, 1);
    expect(summary.pendingDays, 28);
    expect(summary.consistency, closeTo(2 / 3, 0.001));
  });

  test('loads valid notification preferences without enabling by default', () {
    final preferences = NotificationPreferences.fromFirestore({
      'enabled': true,
      'reminderMinutesSinceMidnight': 7 * 60 + 30,
      'weekdays': [1, 3, 5, 9],
    });

    expect(preferences.enabled, isTrue);
    expect(preferences.reminderTime, '07:30');
    expect(preferences.weekdays, [1, 3, 5]);
    expect(
      NotificationPreferences.fromFirestore(null).enabled,
      isFalse,
    );
  });

  test('resets a streak after a missed day and unlocks milestones', () {
    final summary = StreakSummary.fromCompletionDates(
      [DateTime(2024, 3, 9), DateTime(2024, 3, 11)],
      today: DateTime(2024, 3, 11),
    );

    expect(summary.current, 1);
    expect(summary.longest, 1);
    expect(Achievement.nextFor(6)?.days, 7);
    expect(Achievement.nextFor(100), isNull);
    expect(Achievement.milestones.first.isUnlocked(3), isTrue);
  });

  test('classifies daily status from local date and completion records', () {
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
      habit.statusForDate(
        DateTime(2026, 12, 28),
        today: today,
      ),
      DailyBreakfastStatus.missed,
    );
    expect(
      habit.statusForDate(
        DateTime(2026, 12, 30),
        today: today,
      ),
      DailyBreakfastStatus.pending,
    );
  });

  test('serializes optional onboarding preferences for Firestore', () {
    const preferences = OnboardingPreferences(
      name: 'Sam Lee',
      reminderMinutesSinceMidnight: 8 * 60 + 5,
      weeklyBreakfastGoal: 5,
    );

    expect(preferences.toFirestore(), {
      'name': 'Sam Lee',
      'preferredBreakfastReminderTime': '08:05',
      'weeklyBreakfastGoal': 5,
      'onboardingCompleted': true,
    });
    final skippedPreferences =
        const OnboardingPreferences(name: 'Sam').toFirestore();
    expect(skippedPreferences['preferredBreakfastReminderTime'], isNull);
  });

  testWidgets('signs in, navigates between tabs, and signs out', (tester) async {
    final authService = _FakeAuthService();
    final trackingService = _FakeBreakfastTrackingService();
    await _showUnauthenticatedStartup(
      tester,
      authService,
      trackingService: trackingService,
    );
    expect(find.text('Your morning, your way'), findsOneWidget);

    await _enterOnboardingName(tester, 'Sam Lee');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip this step'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip this step'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'sam@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'breakfast123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sam Lee'), findsOneWidget);
    expect(authService.lastOnboardingPreferences?.name, 'Sam Lee');
    expect(
      authService.lastOnboardingPreferences?.reminderMinutesSinceMidnight,
      isNull,
    );
    expect(authService.lastOnboardingPreferences?.weeklyBreakfastGoal, isNull);
    expect(find.text('0 days in a row'), findsOneWidget);
    expect(
      find.text('Pending - enjoy breakfast when ready.'),
      findsOneWidget,
    );
    expect(find.text('0 of 7'), findsOneWidget);
    expect(find.text('Longest streak'), findsOneWidget);
    expect(find.text('Completion rate'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Mark breakfast complete'));
    await tester.pumpAndSettle();
    expect(find.text('1 day in a row'), findsOneWidget);
    expect(find.text('1 day'), findsOneWidget);
    expect(find.text('Completed - nice work!'), findsOneWidget);
    expect(find.text('1 of 7'), findsOneWidget);
    expect(find.text('14%'), findsOneWidget);
    expect(find.text('Breakfast completed!'), findsOneWidget);
    expect(
      find.text(
        'One healthy morning at a time - you are building a great habit.',
      ),
      findsOneWidget,
    );
    expect(find.text("TODAY'S ENTRY"), findsOneWidget);
    expect(find.textContaining('Logged '), findsOneWidget);
    expect(trackingService.createCount, 1);
    await tester.ensureVisible(find.text("TODAY'S ENTRY"));
    await tester.tap(find.text("TODAY'S ENTRY"));
    await tester.pumpAndSettle();
    expect(find.text("Today's breakfast entry"), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Completed at'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Breakfast calendar'), findsOneWidget);
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly consistency'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Your profile'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('1 day in a row'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(authService.signedIn, isFalse);
  });

  testWidgets('registration reaches Home and Journal', (tester) async {
    final authService = _FakeAuthService();
    await _showUnauthenticatedStartup(tester, authService);
    await _enterOnboardingName(tester, 'Sam Lee');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip this step'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 days'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('register-name')),
          )
          .controller
          ?.text,
      'Sam Lee',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-name')),
      'Sam Lee Updated',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-email')),
      'sam@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password')),
      'breakfast123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-confirm-password')),
      'breakfast123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(authService.lastRegisteredName, 'Sam Lee Updated');
    expect(authService.lastOnboardingPreferences?.weeklyBreakfastGoal, 5);
    expect(find.text('0 days in a row'), findsOneWidget);
    expect(authService.signedIn, isTrue);
    await tester.tap(find.byTooltip('Open journal'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Firebase is not configured. Configure Firebase to use your journal.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('sends a password reset request', (tester) async {
    final authService = _FakeAuthService();
    await _showUnauthenticatedStartup(tester, authService);
    await _enterOnboardingName(tester, 'Sam Lee');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip this step'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip this step'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send reset link'));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('reset-email')),
      'sam@example.com',
    );
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'If an account exists for this email, a password reset link has been sent.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Back to login'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'sam@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'breakfast123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(authService.lastOnboardingPreferences?.name, 'Sam Lee');
  });

  testWidgets('onboarding requires a name before optional preferences', (
    tester,
  ) async {
    final authService = _FakeAuthService();
    await _showUnauthenticatedStartup(tester, authService);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name to continue.'), findsOneWidget);
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
  });

  testWidgets('loads and displays the saved entry for today', (tester) async {
    final now = DateTime.now();
    final trackingService = _FakeBreakfastTrackingService(
      todayEntry: BreakfastEntry(
        userId: 'test-user',
        date: DateTime(now.year, now.month, now.day),
        completedAt: now,
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => HabitProvider(trackingService: trackingService),
        child: MaterialApp(
          home: HomeScreen(authService: _FakeAuthService(signedIn: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Breakfast completed'), findsOneWidget);
    expect(find.text("TODAY'S ENTRY"), findsOneWidget);
    expect(find.textContaining('Logged '), findsOneWidget);
    expect(find.text('1 day in a row'), findsOneWidget);
    expect(find.text('Breakfast completed!'), findsNothing);
  });

  testWidgets(
    'routes an authenticated user from splash to Home',
    (tester) async {
      final authService = _FakeAuthService(signedIn: true);
      await tester.pumpWidget(
        BreakfastHabitStreakApp(
          authService: authService,
          breakfastTrackingService: _FakeBreakfastTrackingService(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 2300));
      await tester.pumpAndSettle();

      expect(find.text('Breakfast Habit Streak'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

  testWidgets(
    'validates registration and toggles password visibility',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RegisterScreen()),
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();
      expect(find.text('Enter your name.'), findsOneWidget);
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('register-name')),
        'Sam Lee',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-email')),
        'sam@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-password')),
        'breakfast123',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-confirm-password')),
        'different123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();

      expect(find.text('Passwords do not match.'), findsOneWidget);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(
        tester.widget<TextFormField>(
          find.byKey(const ValueKey('register-password')),
        ).obscureText,
        isFalse,
      );
    },
  );
}

Future<void> _enterOnboardingName(
  WidgetTester tester,
  String name,
) async {
  await tester.enterText(
    find.byKey(const ValueKey('onboarding-name')),
    name,
  );
}

Future<void> _showUnauthenticatedStartup(
  WidgetTester tester,
  _FakeAuthService authService, {
  BreakfastTrackingService? trackingService,
}) async {
  await tester.pumpWidget(
    BreakfastHabitStreakApp(
      authService: authService,
      breakfastTrackingService:
          trackingService ?? _FakeBreakfastTrackingService(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 2300));
  await tester.pumpAndSettle();
}

class _FakeAuthService extends AuthService {
  _FakeAuthService({this.signedIn = false});

  bool signedIn;
  OnboardingPreferences? lastOnboardingPreferences;
  String? lastRegisteredName;

  @override
  Future<bool> isAuthenticated() async => signedIn;

  @override
  bool get hasCurrentUser => signedIn;

  @override
  Future<String?> loadCurrentUserName() async => 'Sam Lee';

  @override
  Future<void> signIn({
    required String email,
    required String password,
    OnboardingPreferences? onboardingPreferences,
  }) async {
    signedIn = true;
    lastOnboardingPreferences = onboardingPreferences;
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
    OnboardingPreferences? onboardingPreferences,
  }) async {
    signedIn = true;
    lastOnboardingPreferences = onboardingPreferences;
    lastRegisteredName = name;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {
    signedIn = false;
  }
}

class _FakeBreakfastTrackingService extends BreakfastTrackingService {
  _FakeBreakfastTrackingService({
    this.todayEntry,
    List<BreakfastEntry> entries = const [],
  }) : entries = [...entries];

  BreakfastEntry? todayEntry;
  final List<BreakfastEntry> entries;
  int createCount = 0;

  @override
  Future<List<BreakfastEntry>> getAllEntries() async => [
        ...entries,
        if (todayEntry case final entry?)
          if (!entries.any(
            (existing) =>
                existing.date.year == entry.date.year &&
                existing.date.month == entry.date.month &&
                existing.date.day == entry.date.day,
          ))
            entry,
      ];

  @override
  Future<List<BreakfastEntry>> getCurrentWeekEntries() async =>
      todayEntry == null ? [] : [todayEntry!];

  @override
  Future<BreakfastTrackingResult> markCompletedToday() async {
    final existing = todayEntry;
    if (existing != null) {
      return BreakfastTrackingResult(entry: existing, created: false);
    }

    final now = DateTime.now();
    final entry = BreakfastEntry(
      userId: 'test-user',
      date: DateTime(now.year, now.month, now.day),
      completedAt: now,
    );
    todayEntry = entry;
    createCount++;
    return BreakfastTrackingResult(entry: entry, created: true);
  }
}
