import 'package:flutter/material.dart';

import '../models/habit.dart';

class StreakCard extends StatelessWidget {
  const StreakCard({required this.habit, super.key});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final streakLabel = habit.currentStreak == 1 ? 'day' : 'days';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.wb_sunny_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(habit.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              '${habit.currentStreak} $streakLabel in a row',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ],
        ),
      ),
    );
  }
}
