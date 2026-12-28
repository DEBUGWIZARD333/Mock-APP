import 'package:breakfast_habit_streak/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('marks breakfast complete once per app session', (tester) async {
    await tester.pumpWidget(const BreakfastHabitStreakApp());

    expect(find.text('0 days in a row'), findsOneWidget);
    expect(find.text('Mark breakfast complete'), findsOneWidget);

    await tester.tap(find.text('Mark breakfast complete'));
    await tester.pump();

    expect(find.text('1 day in a row'), findsOneWidget);
    expect(find.text('Breakfast completed'), findsOneWidget);
  });
}
