import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../utilities/design_tokens.dart';
import 'app_card.dart';

class StreakCard extends StatelessWidget {
  const StreakCard({required this.habit, super.key});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final streakLabel = habit.currentStreak == 1 ? 'day' : 'days';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: DesignColors.softGreen,
            child: Icon(
              Icons.wb_sunny_outlined,
              size: 32,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(habit.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${habit.currentStreak} $streakLabel in a row',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            habit.completedToday
                ? 'Nice work today!'
                : 'Keep your morning ritual going',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: DesignColors.mutedInk),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
