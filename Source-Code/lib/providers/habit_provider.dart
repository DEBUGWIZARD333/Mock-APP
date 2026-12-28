import 'package:flutter/foundation.dart';

import '../models/habit.dart';

class HabitProvider extends ChangeNotifier {
  Habit _breakfastHabit = const Habit(
    name: 'Eat breakfast',
    currentStreak: 0,
    completedToday: false,
  );

  Habit get breakfastHabit => _breakfastHabit;

  void markBreakfastComplete() {
    if (_breakfastHabit.completedToday) {
      return;
    }

    _breakfastHabit = Habit(
      name: _breakfastHabit.name,
      currentStreak: _breakfastHabit.currentStreak + 1,
      completedToday: true,
    );
    notifyListeners();
  }
}
