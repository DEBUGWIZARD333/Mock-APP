import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/habit_provider.dart';
import 'routes/app_router.dart';
import 'services/auth_service.dart';
import 'utilities/app_theme.dart';

class BreakfastHabitStreakApp extends StatefulWidget {
  const BreakfastHabitStreakApp({
    this.authService,
    super.key,
  });

  final AuthService? authService;

  @override
  State<BreakfastHabitStreakApp> createState() =>
      _BreakfastHabitStreakAppState();
}

class _BreakfastHabitStreakAppState extends State<BreakfastHabitStreakApp> {
  late final _router = createAppRouter(
    authService: widget.authService,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HabitProvider(),
      child: MaterialApp.router(
        title: 'Breakfast Habit Streak',
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }
}
