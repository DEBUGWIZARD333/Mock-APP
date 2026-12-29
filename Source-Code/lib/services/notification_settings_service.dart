import 'package:flutter/services.dart';

import '../models/achievement.dart';
import '../models/notification_history_record.dart';
import '../models/notification_preferences.dart';
import 'local_data_store.dart';
import 'local_notification_service.dart';

class NotificationSettingsService {
  NotificationSettingsService({LocalNotificationService? localNotifications})
    : _localNotifications =
          localNotifications ?? LocalNotificationService.instance;

  static const _preferencesKey = 'notificationPreferences';
  static const _historyKey = 'notificationHistory';

  final LocalNotificationService _localNotifications;

  Future<NotificationPreferences> loadPreferences() async {
    try {
      return NotificationPreferences.fromJson(
        await LocalDataStore.readMap(_preferencesKey),
      );
    } on FormatException {
      throw const NotificationSettingsException(
        'Saved reminder settings are damaged and could not be read.',
      );
    }
  }

  Future<void> savePreferences(
    NotificationPreferences preferences, {
    required NotificationPreferences previous,
  }) async {
    if (preferences.reminderMinutesSinceMidnight < 0 ||
        preferences.reminderMinutesSinceMidnight >= 1440 ||
        preferences.weekdays.any((day) => day < 1 || day > 7) ||
        (preferences.enabled && preferences.weekdays.isEmpty)) {
      throw const NotificationSettingsException(
        'Choose a valid reminder time and at least one weekday.',
      );
    }

    if (preferences.enabled) {
      try {
        if (!await _localNotifications.requestPermission()) {
          throw const NotificationSettingsException(
            'Allow notifications in system settings before enabling reminders.',
          );
        }
      } on PlatformException catch (error) {
        throw NotificationSettingsException(
          'Notification permission could not be requested: ${error.message}',
        );
      } on MissingPluginException catch (error) {
        throw NotificationSettingsException(
          'Notifications are unavailable: ${error.message}',
        );
      }
    }

    try {
      await _localNotifications.applyPreferences(preferences);
      await LocalDataStore.writeMap(_preferencesKey, preferences.toJson());
    } on PlatformException catch (error) {
      await _restorePreferences(previous);
      throw NotificationSettingsException(
        'Could not schedule the reminder: ${error.message}',
      );
    } on MissingPluginException catch (error) {
      await _restorePreferences(previous);
      throw NotificationSettingsException(
        'Notifications are unavailable: ${error.message}',
      );
    } on StateError {
      await _restorePreferences(previous);
      throw const NotificationSettingsException(
        'Reminder settings could not be saved on this device.',
      );
    }

    if (preferences.enabled) {
      for (final weekday in preferences.weekdays.toSet()) {
        await _recordOnce(
          'reminder-$weekday-${preferences.reminderMinutesSinceMidnight}',
          type: 'reminder',
          title: 'Breakfast reminder scheduled',
          body:
              'A reminder is set for ${_weekdayName(weekday)} '
              'at ${preferences.reminderTime}.',
        );
      }
    }
  }

  Future<void> recordAchievement(Achievement achievement) async {
    final created = await _recordOnce(
      'achievement-${achievement.days}',
      type: 'achievement',
      title: '${achievement.title} unlocked!',
      body: 'You reached a ${achievement.days}-day breakfast streak.',
    );
    if (created) {
      await _localNotifications.showAchievement(achievement);
    }
  }

  Future<List<NotificationHistoryRecord>> getRecentHistory({
    int limit = 50,
  }) async {
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'Must be from 1 to 100.');
    }
    final records = await _readHistory()
      ..sort((left, right) {
        final leftDate =
            left.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final rightDate =
            right.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return rightDate.compareTo(leftDate);
      });
    return records.take(limit).toList(growable: false);
  }

  Future<void> clearHistory() async {
    await LocalDataStore.remove(_historyKey);
  }

  Future<void> _restorePreferences(NotificationPreferences preferences) async {
    try {
      await _localNotifications.applyPreferences(preferences);
    } on PlatformException catch (error) {
      throw NotificationSettingsException(
        'Reminder scheduling failed and could not be rolled back: '
        '${error.message}',
      );
    } on MissingPluginException catch (error) {
      throw NotificationSettingsException(
        'Reminder scheduling failed and its rollback is unavailable: '
        '${error.message}',
      );
    }
  }

  Future<bool> _recordOnce(
    String id, {
    required String type,
    required String title,
    required String body,
  }) async {
    final records = await _readHistory();
    if (records.any((record) => record.id == id)) {
      return false;
    }
    records.add(
      NotificationHistoryRecord(
        id: id,
        type: type,
        title: title,
        body: body,
        createdAt: DateTime.now(),
      ),
    );
    await _writeHistory(records);
    return true;
  }

  Future<List<NotificationHistoryRecord>> _readHistory() async {
    try {
      return (await LocalDataStore.readList(_historyKey))
          .map((data) {
            final id = data['id'];
            final type = data['type'];
            final title = data['title'];
            final body = data['body'];
            final createdAt = data['createdAt'];
            if (id is! String ||
                type is! String ||
                title is! String ||
                body is! String) {
              throw const FormatException(
                'Invalid saved notification history entry.',
              );
            }
            return NotificationHistoryRecord(
              id: id,
              type: type,
              title: title,
              body: body,
              createdAt: createdAt is String
                  ? DateTime.tryParse(createdAt)
                  : null,
            );
          })
          .toList(growable: true);
    } on FormatException {
      throw const NotificationSettingsException(
        'Saved notification history is damaged and could not be read.',
      );
    }
  }

  Future<void> _writeHistory(List<NotificationHistoryRecord> records) async {
    try {
      await LocalDataStore.writeList(
        _historyKey,
        records
            .map(
              (record) => {
                'id': record.id,
                'type': record.type,
                'title': record.title,
                'body': record.body,
                'createdAt': record.createdAt?.toIso8601String(),
              },
            )
            .toList(growable: false),
      );
    } on StateError {
      throw const NotificationSettingsException(
        'Notification history could not be saved on this device.',
      );
    }
  }

  String _weekdayName(int weekday) => const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ][weekday - 1];
}

class NotificationSettingsException implements Exception {
  const NotificationSettingsException(this.message);

  final String message;

  @override
  String toString() => message;
}
