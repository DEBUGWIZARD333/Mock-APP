import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/achievement.dart';
import '../models/breakfast_entry.dart';
import '../models/habit.dart';
import '../models/streak_summary.dart';
import '../services/breakfast_tracking_service.dart';
import '../services/notification_settings_service.dart';
import '../utilities/calendar_date.dart';

class HabitProvider extends ChangeNotifier {
  HabitProvider({
    BreakfastTrackingService? trackingService,
    NotificationSettingsService? notificationService,
  })  : _trackingService = trackingService ?? BreakfastTrackingService(),
        _notificationService =
            notificationService ?? NotificationSettingsService() {
    _lastObservedLocalDate = CalendarDate.fromDateTime(DateTime.now());
    _scheduleNextLocalDayRefresh();
  }

  final BreakfastTrackingService _trackingService;
  final NotificationSettingsService _notificationService;
  final Set<DateTime> _completionDates = {};
  List<BreakfastEntry> _completionEntries = [];
  BreakfastEntry? _todayEntry;
  bool _isLoadingCompletionHistory = false;
  bool _hasLoadedCompletionHistory = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _notificationErrorMessage;
  int _userDataGeneration = 0;
  DateTime _lastObservedLocalDate = DateTime.utc(1970);
  Timer? _localDayTimer;
  DateTime? _cachedStreakDate;
  StreakSummary? _cachedStreakSummary;

  BreakfastEntry? get todayEntry => _todayEntry;
  bool get isLoadingCurrentWeekEntries => _isLoadingCompletionHistory;
  bool get hasLoadedCurrentWeekEntries => _hasLoadedCompletionHistory;
  bool get isLoadingCompletionHistory => _isLoadingCompletionHistory;
  bool get hasLoadedCompletionHistory => _hasLoadedCompletionHistory;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get notificationErrorMessage => _notificationErrorMessage;
  int get localDataGeneration => _userDataGeneration;
  List<BreakfastEntry> get completionEntries =>
      List.unmodifiable(_completionEntries);
  int get currentStreak => _streakSummary.current;
  int get longestStreak => _streakSummary.longest;
  int get totalCompletedDays => _streakSummary.totalCompletedDays;
  List<Achievement> get achievements => Achievement.milestones;
  Achievement? get nextAchievement => Achievement.nextFor(longestStreak);
  double get nextAchievementProgress {
    final achievement = nextAchievement;
    if (achievement == null) {
      return 1;
    }
    return (currentStreak / achievement.days).clamp(0.0, 1.0).toDouble();
  }

  StreakSummary get _streakSummary {
    final today = CalendarDate.fromDateTime(DateTime.now());
    if (_cachedStreakDate != today || _cachedStreakSummary == null) {
      _cachedStreakDate = today;
      _cachedStreakSummary = StreakSummary.fromCompletionDates(
        _completionDates,
        today: today,
      );
    }
    return _cachedStreakSummary!;
  }

  Habit get breakfastHabit {
    final today = _dateOnly(DateTime.now());
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final weeklyCompletionDays = List<bool>.generate(
      7,
      (index) =>
          _completionDates.contains(weekStart.add(Duration(days: index))),
      growable: false,
    );

    return Habit(
      name: 'Eat breakfast',
      currentStreak: _streakSummary.current,
      completedToday: _completionDates.contains(today),
      longestStreak: _streakSummary.longest,
      totalCompletedDays: _streakSummary.totalCompletedDays,
      weeklyCompletionDays: weeklyCompletionDays,
      completedDates: _completionDates.toList(growable: false),
    );
  }

  Future<void> loadCurrentWeekEntries() => loadCompletionHistory();

  Future<void> loadCompletionHistory({bool preserveExisting = false}) async {
    if (_isLoadingCompletionHistory || _isSubmitting) {
      return;
    }

    final generation = _userDataGeneration;
    _isLoadingCompletionHistory = true;
    _errorMessage = null;
    _todayEntry = null;
    if (!preserveExisting) {
      _hasLoadedCompletionHistory = false;
      _completionEntries = [];
      _completionDates.clear();
      _invalidateStreakSummary();
    }
    notifyListeners();

    try {
      final entries = await _trackingService.getAllEntries();
      if (generation != _userDataGeneration) {
        return;
      }
      _completionEntries = entries;
      _hasLoadedCompletionHistory = true;
      _completionDates.addAll(
        _completionEntries.map((entry) => _dateOnly(entry.date)),
      );
      _invalidateStreakSummary();
      final today = _dateOnly(DateTime.now());
      for (final entry in _completionEntries) {
        if (_dateOnly(entry.date) == today) {
          _todayEntry = entry;
          break;
        }
      }
    } on BreakfastTrackingException catch (error) {
      if (generation == _userDataGeneration) {
        _errorMessage = error.message;
      }
    } finally {
      if (generation == _userDataGeneration) {
        _isLoadingCompletionHistory = false;
        notifyListeners();
      }
    }
  }

  Future<void> markBreakfastComplete() async {
    if (_isLoadingCompletionHistory || _isSubmitting || _todayEntry != null) {
      return;
    }

    final generation = _userDataGeneration;
    final previousLongestStreak = _streakSummary.longest;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _trackingService.markCompletedToday();
      if (generation != _userDataGeneration) {
        return;
      }
      _todayEntry = result.entry;
      _completionDates.add(_dateOnly(result.entry.date));
      _invalidateStreakSummary();
      if (!_completionEntries.any(
        (entry) => _dateOnly(entry.date) == _dateOnly(result.entry.date),
      )) {
        _completionEntries = [..._completionEntries, result.entry];
      }
      await _recordNewAchievements(
        previousLongestStreak,
        _streakSummary.longest,
      );
    } on BreakfastTrackingException catch (error) {
      if (generation == _userDataGeneration) {
        _errorMessage = error.message;
      }
    } finally {
      if (generation == _userDataGeneration) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  void clearUserData() {
    _userDataGeneration++;
    _completionDates.clear();
    _invalidateStreakSummary();
    _completionEntries = [];
    _todayEntry = null;
    _isLoadingCompletionHistory = false;
    _isSubmitting = false;
    _hasLoadedCompletionHistory = false;
    _errorMessage = null;
    _notificationErrorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _localDayTimer?.cancel();
    super.dispose();
  }

  void _scheduleNextLocalDayRefresh() {
    final now = DateTime.now();
    final nextLocalMidnight = DateTime(now.year, now.month, now.day + 1);
    _localDayTimer = Timer(
      nextLocalMidnight.difference(now),
      _handleLocalDayBoundary,
    );
  }

  void _handleLocalDayBoundary() {
    final currentDate = CalendarDate.fromDateTime(DateTime.now());
    if (currentDate != _lastObservedLocalDate) {
      _lastObservedLocalDate = currentDate;
      notifyListeners();
      if (_hasLoadedCompletionHistory) {
        unawaited(loadCompletionHistory(preserveExisting: true));
      }
    }
    _scheduleNextLocalDayRefresh();
  }

  void _invalidateStreakSummary() {
    _cachedStreakDate = null;
    _cachedStreakSummary = null;
  }

  Future<void> _recordNewAchievements(int previousLongest, int longest) async {
    _notificationErrorMessage = null;
    for (final achievement in Achievement.milestones) {
      if (previousLongest >= achievement.days || longest < achievement.days) {
        continue;
      }
      try {
        await _notificationService.recordAchievement(achievement);
      } on NotificationSettingsException catch (error) {
        _notificationErrorMessage = error.message;
      } on PlatformException catch (error) {
        _notificationErrorMessage =
            'Achievement notification could not be shown: ${error.message}';
      } on MissingPluginException catch (error) {
        _notificationErrorMessage =
            'Achievement notifications are unavailable: ${error.message}';
      }
    }
  }

  DateTime _dateOnly(DateTime date) => CalendarDate.fromDateTime(date);
}
