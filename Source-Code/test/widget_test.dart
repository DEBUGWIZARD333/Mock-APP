import 'package:breakfast_habit_streak/app.dart';
import 'package:breakfast_habit_streak/models/onboarding_preferences.dart';
import 'package:breakfast_habit_streak/screens/register_screen.dart';
import 'package:breakfast_habit_streak/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    await _showUnauthenticatedStartup(tester, authService);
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
    expect(find.text('Ready when you are'), findsOneWidget);
    expect(find.text('0 of 7'), findsOneWidget);
    expect(find.text('Longest streak'), findsOneWidget);
    expect(find.text('Completion rate'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Mark breakfast complete'));
    await tester.pump();
    expect(find.text('1 day in a row'), findsOneWidget);
    expect(find.text('1 day'), findsOneWidget);
    expect(find.text('Completed - nice work!'), findsOneWidget);
    expect(find.text('1 of 7'), findsOneWidget);
    expect(find.text('14%'), findsOneWidget);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Your breakfast history will appear here.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('Your habit insights will appear here.'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Your profile and preferences will appear here.'),
      findsOneWidget,
    );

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
    expect(find.text('Your breakfast notes will appear here.'), findsOneWidget);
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

  testWidgets(
    'routes an authenticated user from splash to Home',
    (tester) async {
      final authService = _FakeAuthService(signedIn: true);
      await tester.pumpWidget(
        BreakfastHabitStreakApp(authService: authService),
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
  _FakeAuthService authService,
) async {
  await tester.pumpWidget(BreakfastHabitStreakApp(authService: authService));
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
