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

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final Future<String?> _nameFuture;
  late final AnimationController _celebrationController;
  late final Animation<double> _celebrationScale;
  bool _showCelebration = false;

  AuthService get _authService => widget.authService ?? AuthService();

  @override
  void initState() {
    super.initState();
    _nameFuture = _authService.loadCurrentUserName();
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _celebrationScale = CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HabitProvider>().loadCurrentWeekEntries();
      }
    });
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    super.dispose();
  }

  Future<void> _markBreakfastComplete() async {
    final habitProvider = context.read<HabitProvider>();
    await habitProvider.markBreakfastComplete();

    if (!mounted ||
        habitProvider.errorMessage != null ||
        habitProvider.todayEntry == null) {
      return;
    }

    setState(() => _showCelebration = true);
    _celebrationController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final habitProvider = context.watch<HabitProvider>();
    final habit = habitProvider.breakfastHabit;
    final now = DateTime.now();
    final todayStatus = habit.statusForDate(now, today: now);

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
                    if (_showCelebration) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _buildCelebrationCard(context, habit),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    _buildStreakCard(context, habit),
                    const SizedBox(height: AppSpacing.lg),
                    _buildTodayCard(
                      context,
                      status: todayStatus,
                      isLoading:
                          habitProvider.isLoadingCurrentWeekEntries,
                      isSubmitting: habitProvider.isSubmitting,
                      onComplete: _markBreakfastComplete,
                    ),
                    if (habitProvider.todayEntry case final entry?) ...[
                      const SizedBox(height: AppSpacing.md),
                      _buildTodayEntryCard(context, entry),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    _buildWeeklyCard(
                      context,
                      habit,
                      now,
                      hasLoadedEntries:
                          habitProvider.hasLoadedCurrentWeekEntries,
                      isLoading:
                          habitProvider.isLoadingCurrentWeekEntries,
                    ),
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

  Widget _buildCelebrationCard(BuildContext context, Habit habit) {
    final theme = Theme.of(context);
    final message = habit.currentStreak >= 7
        ? 'A whole week of showing up. Keep that momentum going!'
        : 'One healthy morning at a time - you are building a great habit.';

    return FadeTransition(
      opacity: _celebrationController,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: DesignColors.softGreen,
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        child: Row(
          children: [
            ScaleTransition(
              scale: _celebrationScale,
              child: const CircleAvatar(
                backgroundColor: DesignColors.green,
                child: Icon(
                  Icons.check_rounded,
                  color: DesignColors.white,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Breakfast completed!',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: DesignColors.deepGreen,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(message, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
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
    BuildContext context, {
    required DailyBreakfastStatus status,
    required bool isLoading,
    required bool isSubmitting,
    required VoidCallback onComplete,
  }) {
    final theme = Theme.of(context);
    final isBusy = isLoading || isSubmitting;
    final isComplete = status == DailyBreakfastStatus.completed;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: _statusBackground(status),
                child: Icon(
                  _statusIcon(status),
                  color: _statusColor(status),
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
                      _statusMessage(status),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: _statusColor(status),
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
                    isComplete ? _statusIcon(status) : Icons.restaurant_outlined,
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
      padding: EdgeInsets.zero,
      child: Semantics(
        button: true,
        label: "View today's breakfast entry",
        child: InkWell(
          onTap: () => _showTodayEntryDetails(context, entry),
          child: Padding(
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
                const SizedBox(width: AppSpacing.sm),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTodayEntryDetails(
    BuildContext context,
    BreakfastEntry entry,
  ) {
    final time = TimeOfDay.fromDateTime(entry.completedAt.toLocal())
        .format(context);

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Today's breakfast entry"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _entryDetail(context, 'Status', 'Completed'),
            const SizedBox(height: AppSpacing.md),
            _entryDetail(context, 'Date', _formatDate(entry.date)),
            const SizedBox(height: AppSpacing.md),
            _entryDetail(context, 'Completed at', time),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _entryDetail(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }

  Widget _buildWeeklyCard(
    BuildContext context,
    Habit habit,
    DateTime date, {
    required bool hasLoadedEntries,
    required bool isLoading,
  }) {
    final theme = Theme.of(context);
    if (!hasLoadedEntries) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            if (isLoading) ...[
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Text(
                isLoading
                    ? "Loading this week's breakfast status..."
                    : "This week's breakfast status is unavailable.",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: DesignColors.mutedInk,
                ),
              ),
            ),
          ],
        ),
      );
    }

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
              final dayDate = weekStart.add(Duration(days: index));
              final status = habit.statusForDate(dayDate, today: date);
              final completed = status == DailyBreakfastStatus.completed;
              final isToday = _isSameDay(
                dayDate,
                date,
              );

              return Expanded(
                child: Semantics(
                  label: '${dayNames[index]}: ${_statusName(status)}',
                  child: Column(
                    children: [
                      Text(
                        dayNames[index],
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: _statusColor(status),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: completed
                              ? DesignColors.green
                              : _statusBackground(status),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _statusColor(status),
                            width: isToday ? 2 : 1,
                          ),
                        ),
                        child: Icon(
                          _statusIcon(status),
                          size: 17,
                          color: completed
                              ? DesignColors.white
                              : _statusColor(status),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: DailyBreakfastStatus.values
                .map((status) => _buildStatusLegendItem(context, status))
                .toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusLegendItem(
    BuildContext context,
    DailyBreakfastStatus status,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          _statusIcon(status),
          size: 18,
          color: _statusColor(status),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          _statusName(status),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _statusColor(status),
              ),
        ),
      ],
    );
  }

  Color _statusColor(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => DesignColors.green,
      DailyBreakfastStatus.missed => DesignColors.error,
      DailyBreakfastStatus.pending => DesignColors.mutedInk,
    };
  }

  Color _statusBackground(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => DesignColors.softGreen,
      DailyBreakfastStatus.missed => const Color(0xFFFCE8E6),
      DailyBreakfastStatus.pending => DesignColors.cream,
    };
  }

  IconData _statusIcon(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => Icons.check_rounded,
      DailyBreakfastStatus.missed => Icons.close_rounded,
      DailyBreakfastStatus.pending => Icons.schedule_outlined,
    };
  }

  String _statusName(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => 'Completed',
      DailyBreakfastStatus.missed => 'Missed',
      DailyBreakfastStatus.pending => 'Pending',
    };
  }

  String _statusMessage(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => 'Completed - nice work!',
      DailyBreakfastStatus.missed => 'Missed - today is a fresh start.',
      DailyBreakfastStatus.pending => 'Pending - enjoy breakfast when ready.',
    };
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
      DateTime.utc(date.year, date.month, date.day);

  bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
