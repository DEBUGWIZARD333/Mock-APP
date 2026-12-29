import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/period_summary.dart';
import '../providers/habit_provider.dart';
import '../utilities/calendar_date.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/status_message.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final provider = context.read<HabitProvider>();
      if (!provider.hasLoadedCompletionHistory &&
          !provider.isLoadingCompletionHistory) {
        provider.loadCompletionHistory();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final now = DateTime.now();
    final dates = provider.completionEntries
        .map((entry) => entry.date)
        .toList(growable: false);
    final today = CalendarDate.fromDateTime(now);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final monthStart = DateTime.utc(today.year, today.month);
    final monthlyDays = DateTime(today.year, today.month + 1, 0).day;
    final week = PeriodSummary.calculate(
      completionDates: dates,
      startDate: weekStart,
      dayCount: 7,
      today: today,
    );
    final month = PeriodSummary.calculate(
      completionDates: dates,
      startDate: monthStart,
      dayCount: monthlyDays,
      today: today,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Breakfast insights')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: provider.isLoadingCompletionHistory &&
                  !provider.hasLoadedCompletionHistory
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (provider.errorMessage case final message?) ...[
                      StatusMessage(message: message, isError: true),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (dates.isEmpty && provider.hasLoadedCompletionHistory)
                      const AppCard(
                        child: Text(
                          'Your charts will grow with your real breakfast '
                          'records. Complete a breakfast to get started.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    _buildPeriodCard(
                      context,
                      title: 'This week',
                      summary: week,
                      daysLabel: 'of 7 days',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildPeriodCard(
                      context,
                      title: 'This month',
                      summary: month,
                      daysLabel: 'completed',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: DesignColors.softGreen,
                            child: Icon(
                              Icons.emoji_events_outlined,
                              color: DesignColors.green,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Longest streak',
                                  style:
                                      Theme.of(context).textTheme.bodyMedium,
                                ),
                                Text(
                                  '${provider.longestStreak} days',
                                  style:
                                      Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  '${provider.totalCompletedDays} total '
                                  'breakfasts completed',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildWeeklyChart(context, dates, today),
                    const SizedBox(height: AppSpacing.md),
                    _buildMonthlyChart(context, dates, today),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildPeriodCard(
    BuildContext context, {
    required String title,
    required PeriodSummary summary,
    required String daysLabel,
  }) {
    final rate = (summary.consistency * 100).round();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(
                '$rate%',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: DesignColors.green,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: summary.consistency,
              minHeight: 8,
              backgroundColor: DesignColors.softGreen,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              _summaryItem(
                context,
                'Completed',
                '${summary.completedDays} $daysLabel',
              ),
              _summaryItem(context, 'Missed', '${summary.missedDays} days'),
              _summaryItem(context, 'Pending', '${summary.pendingDays} days'),
              _summaryItem(
                context,
                'Consistency',
                '${summary.completedDays} / '
                    '${summary.completedDays + summary.missedDays}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(BuildContext context, String label, String value) {
    return SizedBox(
      width: 130,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Theme.of(context).textTheme.titleSmall),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(
    BuildContext context,
    List<DateTime> dates,
    DateTime today,
  ) {
    final localToday = CalendarDate.fromDateTime(today);
    final thisWeek =
        localToday.subtract(Duration(days: localToday.weekday - 1));
    final firstWeek = thisWeek.subtract(const Duration(days: 35));
    final groups = List.generate(6, (index) {
      final start = firstWeek.add(Duration(days: index * 7));
      final summary = PeriodSummary.calculate(
        completionDates: dates,
        startDate: start,
        dayCount: 7,
        today: localToday,
      );
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: summary.consistency * 100,
            width: 22,
            color: DesignColors.green,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
        ],
      );
    });

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Weekly consistency',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: 100,
                minY: 0,
                barGroups: groups,
                gridData: const FlGridData(show: true, horizontalInterval: 25),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      interval: 25,
                      getTitlesWidget: (value, meta) => Text(
                        '${value.round()}%',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= 6) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          _shortDate(
                            context,
                            firstWeek.add(Duration(days: index * 7)),
                          ),
                          style: Theme.of(context).textTheme.labelSmall,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart(
    BuildContext context,
    List<DateTime> dates,
    DateTime today,
  ) {
    final localToday = CalendarDate.fromDateTime(today);
    final firstMonth = DateTime.utc(localToday.year, localToday.month - 5);
    final spots = List.generate(6, (index) {
      final month = DateTime.utc(
        firstMonth.year,
        firstMonth.month + index,
      );
      final dayCount =
          DateTime(month.year, month.month + 1, 0).day;
      final summary = PeriodSummary.calculate(
        completionDates: dates,
        startDate: month,
        dayCount: dayCount,
        today: localToday,
      );
      return FlSpot(index.toDouble(), summary.consistency * 100);
    });

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Monthly performance',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: 5,
                minY: 0,
                maxY: 100,
                gridData: const FlGridData(show: true, horizontalInterval: 25),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: DesignColors.green,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: DesignColors.softGreen,
                    ),
                  ),
                ],
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      interval: 25,
                      getTitlesWidget: (value, meta) => Text(
                        '${value.round()}%',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= 6) {
                          return const SizedBox.shrink();
                        }
                        final month = DateTime.utc(
                          firstMonth.year,
                          firstMonth.month + index,
                        );
                        return Text(
                          MaterialLocalizations.of(context)
                              .formatMonthYear(month)
                              .split(' ')
                              .first,
                          style: Theme.of(context).textTheme.labelSmall,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _shortDate(BuildContext context, DateTime date) {
    final formatted = MaterialLocalizations.of(context).formatShortDate(date);
    return formatted;
  }
}
