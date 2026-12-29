import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/breakfast_entry.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../services/auth_service.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/status_message.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({this.authService, super.key});

  final AuthService? authService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Future<String?> _nameFuture;

  AuthService get _authService => widget.authService ?? AuthService();

  @override
  void initState() {
    super.initState();
    _nameFuture = _authService.loadCurrentUserName();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HabitProvider>().loadTodayEntry();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final habitProvider = context.watch<HabitProvider>();
    final habit = habitProvider.breakfastHabit;
    final now = DateTime.now();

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
      body: FutureBuilder<String?>(
        future: _nameFuture,
        builder: (context, snapshot) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (habitProvider.errorMessage case final message?) ...[
                      StatusMessage(message: message, isError: true),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    if (snapshot.hasError) ...[
                      StatusMessage(
                        message:
                            'Could not load your profile name: '
                            '${snapshot.error}',
                        isError: true,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    _buildGreeting(
                      context,
                      name: snapshot.data,
                      date: now,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _buildStreakCard(context, habit),
                    const SizedBox(height: AppSpacing.lg),
                    _buildTodayCard(
                      context,
                      habit,
                      isLoading: habitProvider.isLoadingTodayEntry,
                      isSubmitting: habitProvider.isSubmitting,
                      onComplete: context
                          .read<HabitProvider>()
                          .markBreakfastComplete,
                    ),
                    if (habitProvider.todayEntry case final entry?) ...[
                      const SizedBox(height: AppSpacing.md),
                      _buildTodayEntryCard(context, entry),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    _buildWeeklyCard(context, habit, now),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            context,
                            icon: Icons.emoji_events_outlined,
                            label: 'Longest streak',
                            value: _dayCount(habit.longestStreak),
                            detail: 'Personal best',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _buildStatCard(
                            context,
                            icon: Icons.pie_chart_outline,
                            label: 'Completion rate',
                            value:
                                '${(habit.weeklyCompletionRate * 100).round()}%',
                            detail: 'This week',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildGreeting(
    BuildContext context, {
    required String? name,
    required DateTime date,
  }) {
    final theme = Theme.of(context);
    final greeting = switch (date.hour) {
      >= 5 && < 12 => 'Good morning',
      >= 12 && < 17 => 'Good afternoon',
      _ => 'Good evening',
    };
    final displayName = name?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          displayName == null || displayName.isEmpty
              ? '$greeting!'
              : '$greeting, $displayName',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _formatDate(date),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: DesignColors.mutedInk,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Small, steady mornings add up.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: DesignColors.mutedInk,
          ),
        ),
      ],
    );
  }

  Widget _buildStreakCard(BuildContext context, Habit habit) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [DesignColors.deepGreen, DesignColors.green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CURRENT STREAK',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: DesignColors.softGreen,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${_dayCount(habit.currentStreak)} in a row',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: DesignColors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  habit.completedToday
                      ? 'You showed up for yourself today.'
                      : 'Your next breakfast is a fresh opportunity.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: DesignColors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          CircleAvatar(
            radius: 30,
            backgroundColor: const Color(0x24FFFFFF),
            child: const Icon(
              Icons.wb_sunny_outlined,
              size: 32,
              color: DesignColors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayCard(
    BuildContext context,
    Habit habit, {
    required bool isLoading,
    required bool isSubmitting,
    required VoidCallback onComplete,
  }) {
    final theme = Theme.of(context);
    final isBusy = isLoading || isSubmitting;
    final isComplete = habit.completedToday;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: DesignColors.softGreen,
                child: Icon(
                  isComplete
                      ? Icons.check_rounded
                      : Icons.restaurant_outlined,
                  color: DesignColors.green,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("TODAY'S BREAKFAST", style: theme.textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      isComplete
                          ? 'Completed - nice work!'
                          : 'Ready when you are',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: DesignColors.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: isBusy || isComplete ? null : onComplete,
            icon: isBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: DesignColors.deepGreen,
                    ),
                  )
                : Icon(
                    isComplete
                        ? Icons.check_rounded
                        : Icons.restaurant_outlined,
                  ),
            label: Text(
              isLoading
                  ? "Checking today's entry..."
                  : isSubmitting
                      ? 'Saving breakfast...'
                      : isComplete
                          ? 'Breakfast completed'
                          : 'Mark breakfast complete',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayEntryCard(
    BuildContext context,
    BreakfastEntry entry,
  ) {
    final theme = Theme.of(context);
    final time = TimeOfDay.fromDateTime(entry.completedAt.toLocal())
        .format(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: DesignColors.softGreen,
            child: Icon(Icons.check_rounded, color: DesignColors.green),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("TODAY'S ENTRY", style: theme.textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Logged ${_formatDate(entry.date)} at $time',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: DesignColors.mutedInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCard(
    BuildContext context,
    Habit habit,
    DateTime date,
  ) {
    final theme = Theme.of(context);
    final weekStart = _dateOnly(date).subtract(
      Duration(days: date.weekday - 1),
    );
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('This week', style: theme.textTheme.titleLarge),
              Text(
                '${habit.weeklyCompletionCount} of 7',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: DesignColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Breakfasts completed',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: DesignColors.mutedInk,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: habit.weeklyCompletionRate,
              minHeight: 8,
              backgroundColor: DesignColors.softGreen,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: List.generate(dayNames.length, (index) {
              final completed = habit.weeklyCompletionDays[index];
              final isToday = _isSameDay(
                weekStart.add(Duration(days: index)),
                date,
              );

              return Expanded(
                child: Semantics(
                  label:
                      '${dayNames[index]}: '
                      '${completed ? 'breakfast completed' : 'not completed'}',
                  child: Column(
                    children: [
                      Text(
                        dayNames[index],
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isToday
                              ? DesignColors.green
                              : DesignColors.mutedInk,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: completed
                              ? DesignColors.green
                              : DesignColors.cream,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: completed || !isToday
                                ? DesignColors.outline
                                : DesignColors.green,
                            width: isToday && !completed ? 2 : 1,
                          ),
                        ),
                        child: completed
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: DesignColors.white,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required String detail,
  }) {
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: DesignColors.green),
          const SizedBox(height: AppSpacing.md),
          Text(label, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(value, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            detail,
            style: theme.textTheme.bodySmall?.copyWith(
              color: DesignColors.mutedInk,
            ),
          ),
        ],
      ),
    );
  }

  String _dayCount(int days) => '$days ${days == 1 ? 'day' : 'days'}';

  String _formatDate(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${weekdays[date.weekday - 1]}, '
        '${months[date.month - 1]} ${date.day}';
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
