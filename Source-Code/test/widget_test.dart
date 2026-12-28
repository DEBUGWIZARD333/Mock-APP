import 'package:breakfast_habit_streak/app.dart';
import 'package:breakfast_habit_streak/screens/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('marks breakfast complete once per app session', (tester) async {
    await _showUnauthenticatedStartup(tester);
    expect(find.text('Your morning, your way'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to app'));
    await tester.pumpAndSettle();

    expect(find.text('0 days in a row'), findsOneWidget);
    expect(find.text('Mark breakfast complete'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Mark breakfast complete'));
    await tester.pump();

    expect(find.text('1 day in a row'), findsOneWidget);
    expect(find.text('Breakfast completed'), findsOneWidget);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Your breakfast history will appear here.'),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsOneWidget);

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
  });

  testWidgets('navigates through registration and journal', (tester) async {
    await _showUnauthenticatedStartup(tester);
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Start a new streak'), findsOneWidget);

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.text('Continue to app'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open journal'));
    await tester.pumpAndSettle();
    expect(find.text('Your breakfast notes will appear here.'), findsOneWidget);
  });

  testWidgets('routes authenticated users from splash to home', (tester) async {
    await tester.pumpWidget(
      BreakfastHabitStreakApp(isAuthenticated: () async => true),
    );
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();

    expect(find.text('Breakfast Habit Streak'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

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

      await tester.enterText(
        find.byKey(const ValueKey('register-confirm-password')),
        'breakfast123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();
      expect(
        find.text(
          'Firebase is not configured. Add the Firebase options before '
          'creating an account.',
        ),
        findsOneWidget,
      );
    },
  );
}

Future<void> _showUnauthenticatedStartup(WidgetTester tester) async {
  await tester.pumpWidget(const BreakfastHabitStreakApp());
  await tester.pump(const Duration(milliseconds: 2300));
  await tester.pumpAndSettle();
}
