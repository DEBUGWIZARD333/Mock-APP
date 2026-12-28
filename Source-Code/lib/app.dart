import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/habit_provider.dart';
import 'screens/home_screen.dart';
import 'utilities/app_theme.dart';

class BreakfastHabitStreakApp extends StatelessWidget {
  const BreakfastHabitStreakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HabitProvider(),
      child: MaterialApp(
        title: 'Breakfast Habit Streak',
        theme: AppTheme.light,
        home: const HomeScreen(),
      ),
    );
  }
}
