import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/habit_provider.dart';
import '../utilities/design_tokens.dart';
import '../widgets/streak_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final habit = context.watch<HabitProvider>().breakfastHabit;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Breakfast Habit Streak'),
        actions: [
          IconButton(
            onPressed: () => context.push('/journal'),
            tooltip: 'Open journal',
            icon: const Icon(Icons.menu_book_outlined),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'A fresh start, one morning at a time.',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: DesignColors.mutedInk,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                StreakCard(habit: habit),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: habit.completedToday
                      ? null
                      : context.read<HabitProvider>().markBreakfastComplete,
                  child: Text(
                    habit.completedToday
                        ? 'Breakfast completed'
                        : 'Mark breakfast complete',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
