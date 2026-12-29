import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../models/achievement.dart';
import '../models/notification_preferences.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final instance = LocalNotificationService._();
  static const _reminderIdBase = 1000;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _initialization;

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localTimezone));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return true;
  }

  Future<void> applyPreferences(NotificationPreferences preferences) async {
    await initialize();
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      await _plugin.cancel(_reminderIdBase + weekday);
    }
    if (!preferences.enabled || preferences.weekdays.isEmpty) {
      return;
    }

    final now = timezone.TZDateTime.now(timezone.local);
    final hour = preferences.reminderMinutesSinceMidnight ~/ 60;
    final minute = preferences.reminderMinutesSinceMidnight % 60;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'breakfast_reminders',
        'Breakfast reminders',
        channelDescription: 'Your scheduled breakfast reminders.',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    for (final weekday in preferences.weekdays.toSet()) {
      var scheduled = timezone.TZDateTime(
        timezone.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        _reminderIdBase + weekday,
        'Breakfast time',
        'Take a moment for your breakfast routine.',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'breakfast_reminder:$weekday',
      );
    }
  }

  Future<void> showAchievement(Achievement achievement) async {
    await initialize();
    await _plugin.show(
      2000 + achievement.days,
      '${achievement.title} unlocked!',
      'You reached a ${achievement.days}-day breakfast streak.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'breakfast_achievements',
          'Breakfast achievements',
          channelDescription: 'Streak and breakfast milestones.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: 'achievement:${achievement.days}',
    );
  }

  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  Future<void> cancelReminders() async {
    if (_initialization == null) {
      return;
    }
    await initialize();
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      await _plugin.cancel(_reminderIdBase + weekday);
    }
  }
}
