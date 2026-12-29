import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/habit_provider.dart';
import 'providers/app_theme_controller.dart';
import 'routes/app_router.dart';
import 'services/auth_service.dart';
import 'services/breakfast_tracking_service.dart';
import 'utilities/app_theme.dart';

class BreakfastHabitStreakApp extends StatefulWidget {
  const BreakfastHabitStreakApp({
    this.authService,
    this.breakfastTrackingService,
    super.key,
  });

  final AuthService? authService;
  final BreakfastTrackingService? breakfastTrackingService;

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
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => HabitProvider(
            trackingService: widget.breakfastTrackingService,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => AppThemeController()..load(),
        ),
      ],
      child: Consumer<AppThemeController>(
        builder: (context, themeController, child) => MaterialApp.router(
          title: 'Breakfast Habit Streak',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeController.themeMode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
