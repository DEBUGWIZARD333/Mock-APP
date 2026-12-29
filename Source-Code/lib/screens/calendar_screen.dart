import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/breakfast_entry.dart';
import '../models/habit.dart';
import '../models/period_summary.dart';
import '../providers/habit_provider.dart';
import '../utilities/calendar_date.dart';
import '../utilities/daily_status_presentation.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/status_message.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = CalendarDate.fromDateTime(now);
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

  void _changeMonth(int offset) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + offset,
      );
      if (_selectedDate.year != _visibleMonth.year ||
          _selectedDate.month != _visibleMonth.month) {
        _selectedDate = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final today = DateTime.now();
    final entries = provider.completionEntries;
    final completedDates = entries.map((entry) => entry.date).toList();
    final dayCount = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final summary = PeriodSummary.calculate(
      completionDates: completedDates,
      startDate: _visibleMonth,
      dayCount: dayCount,
      today: today,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Breakfast calendar')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: !provider.hasLoadedCompletionHistory
              ? provider.isLoadingCompletionHistory ||
                      provider.errorMessage == null
                  ? const Center(child: CircularProgressIndicator())
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusMessage(
                              message: provider.errorMessage!,
                              isError: true,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            OutlinedButton.icon(
                              onPressed: () => provider.loadCompletionHistory(),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Try again'),
                            ),
                          ],
                        ),
                      ),
                    )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (provider.errorMessage case final message?) ...[
                      StatusMessage(message: message, isError: true),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppCard(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => _changeMonth(-1),
                                tooltip: 'Previous month',
                                icon: const Icon(Icons.chevron_left_rounded),
                              ),
                              Expanded(
                                child: Text(
                                  MaterialLocalizations.of(context)
                                      .formatMonthYear(_visibleMonth),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              IconButton(
                                onPressed: () => _changeMonth(1),
                                tooltip: 'Next month',
                                icon: const Icon(Icons.chevron_right_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _buildWeekdayLabels(context),
                          const SizedBox(height: AppSpacing.sm),
                          _buildMonthGrid(
                            context,
                            dayCount: dayCount,
                            today: today,
                            completedDates: completedDates,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildLegend(context),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Monthly summary',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.xl,
                            runSpacing: AppSpacing.md,
                            children: [
                              _summaryValue(
                                context,
                                'Completed',
                                summary.completedDays,
                              ),
                              _summaryValue(
                                context,
                                'Missed',
                                summary.missedDays,
                              ),
                              _summaryValue(
                                context,
                                'Pending',
                                summary.pendingDays,
                              ),
                              _summaryValue(
                                context,
                                'Consistency',
                                '${(summary.consistency * 100).round()}%',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildSelectedDateDetails(
                      context,
                      today: today,
                      completedDates: completedDates,
                      entry: _entryForDate(entries, _selectedDate),
                      historyLoaded: true,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildWeekdayLabels(BuildContext context) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      children: labels
          .map(
            (label) => Expanded(
              child: Center(
                child: Text(
                  label,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: DesignColors.mutedInk),
                ),
              ),
            ),
          )
          .toList(growable: false),
    );
  }

  Widget _buildMonthGrid(
    BuildContext context, {
    required int dayCount,
    required DateTime today,
    required List<DateTime> completedDates,
  }) {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final cellCount = ((firstDay.weekday - 1 + dayCount + 6) ~/ 7) * 7;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cellCount,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: AppSpacing.xs,
        crossAxisSpacing: AppSpacing.xs,
      ),
      itemBuilder: (context, index) {
        final day = index - firstDay.weekday + 2;
        if (day < 1 || day > dayCount) {
          return const SizedBox.shrink();
        }

        final date = CalendarDate.fromDateTime(
          DateTime(_visibleMonth.year, _visibleMonth.month, day),
        );
        final status = _statusFor(date, today, completedDates);
        final isSelected = CalendarDate.fromDateTime(_selectedDate) == date;
        final isToday = CalendarDate.fromDateTime(today) == date;
        final color = DailyStatusPresentation.color(status);

        return Semantics(
          button: true,
          selected: isSelected,
          label: '${MaterialLocalizations.of(context).formatMediumDate(date)}: '
              '${DailyStatusPresentation.label(status)}',
          child: Tooltip(
            message: DailyStatusPresentation.label(status),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => _selectedDate = date),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? DailyStatusPresentation.background(status)
                      : Colors.transparent,
                  border: Border.all(
                    color: isSelected || isToday ? color : Colors.transparent,
                    width: isToday ? 2 : 1,
                  ),
                ),
                child: Center(
                  child: status == DailyBreakfastStatus.completed
                      ? Icon(
                          DailyStatusPresentation.icon(status),
                          color: color,
                          size: 18,
                        )
                      : Text(
                          '$day',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: color),
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLegend(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      children: DailyBreakfastStatus.values
          .map(
            (status) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  DailyStatusPresentation.icon(status),
                  size: 16,
                  color: DailyStatusPresentation.color(status),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  DailyStatusPresentation.label(status),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          )
          .toList(growable: false),
    );
  }

  Widget _buildSelectedDateDetails(
    BuildContext context, {
    required DateTime today,
    required List<DateTime> completedDates,
    required BreakfastEntry? entry,
    required bool historyLoaded,
  }) {
    final status = _statusFor(_selectedDate, today, completedDates);
    final label = DailyStatusPresentation.label(status);
    final formattedDate =
        MaterialLocalizations.of(context).formatFullDate(_selectedDate);
    final completedAt = entry?.completedAt.toLocal();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formattedDate, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                DailyStatusPresentation.icon(status),
                color: DailyStatusPresentation.color(status),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: DailyStatusPresentation.color(status)),
              ),
            ],
          ),
          if (!historyLoaded) ...[
            const SizedBox(height: AppSpacing.sm),
            const Text('Load breakfast history to view this date.'),
          ] else if (completedAt != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Completed at ${TimeOfDay.fromDateTime(completedAt).format(context)}',
            ),
          ] else if (status == DailyBreakfastStatus.missed) ...[
            const SizedBox(height: AppSpacing.sm),
            const Text('No breakfast completion was recorded for this day.'),
          ],
        ],
      ),
    );
  }

  Widget _summaryValue(BuildContext context, String label, Object value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$value', style: Theme.of(context).textTheme.titleMedium),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  DailyBreakfastStatus _statusFor(
    DateTime date,
    DateTime today,
    List<DateTime> completedDates,
  ) {
    if (completedDates.any(
      (completedDate) =>
          CalendarDate.fromDateTime(completedDate) ==
          CalendarDate.fromDateTime(date),
    )) {
      return DailyBreakfastStatus.completed;
    }
    return CalendarDate.fromDateTime(date)
            .isBefore(CalendarDate.fromDateTime(today))
        ? DailyBreakfastStatus.missed
        : DailyBreakfastStatus.pending;
  }

  BreakfastEntry? _entryForDate(List<BreakfastEntry> entries, DateTime date) {
    for (final entry in entries) {
      if (CalendarDate.fromDateTime(entry.date) ==
          CalendarDate.fromDateTime(date)) {
        return entry;
      }
    }
    return null;
  }
}
