import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import '../models/achievement.dart';
import '../models/notification_history_record.dart';
import '../models/notification_preferences.dart';
import 'firebase_service.dart';
import 'local_notification_service.dart';

class NotificationSettingsService {
  NotificationSettingsService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    LocalNotificationService? localNotifications,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore,
        _localNotifications =
            localNotifications ?? LocalNotificationService.instance;

  final FirebaseAuth? _firebaseAuth;
  final FirebaseFirestore? _firestore;
  final LocalNotificationService _localNotifications;

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;
  FirebaseFirestore get _database =>
      _firestore ?? FirebaseFirestore.instance;

  Future<NotificationPreferences> loadPreferences() async {
    final user = _requireCurrentUser();
    try {
      final snapshot = await _userDocument(user.uid).get();
      final data = snapshot.data();
      final stored = data?['notificationPreferences'];
      if (stored is Map<String, dynamic>) {
        return NotificationPreferences.fromFirestore(stored);
      }

      final legacyTime = data?['preferredBreakfastReminderTime'];
      if (legacyTime is String) {
        final parts = legacyTime.split(':');
        final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
        final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
        if (hour != null &&
            minute != null &&
            hour >= 0 &&
            hour < 24 &&
            minute >= 0 &&
            minute < 60) {
          return NotificationPreferences(
            reminderMinutesSinceMidnight: hour * 60 + minute,
          );
        }
      }
      return const NotificationPreferences();
    } on FirebaseException catch (error) {
      throw NotificationSettingsException(_messageFor(error.code));
    }
  }

  Future<void> savePreferences(
    NotificationPreferences preferences, {
    required NotificationPreferences previous,
  }) async {
    final user = _requireCurrentUser();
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
      }
    }

    try {
      await _localNotifications.applyPreferences(preferences);
      await _userDocument(user.uid).set(
        {
          'notificationPreferences': preferences.toFirestore(),
          'preferredBreakfastReminderTime': preferences.enabled
              ? preferences.reminderTime
              : null,
        },
        SetOptions(merge: true),
      );
    } on FirebaseException catch (error) {
      try {
        await _localNotifications.applyPreferences(previous);
      } on PlatformException catch (rollbackError) {
        throw NotificationSettingsException(
          '${_messageFor(error.code)} Local reminder rollback also failed: '
          '${rollbackError.message}',
        );
      }
      throw NotificationSettingsException(_messageFor(error.code));
    } on PlatformException catch (error) {
      throw NotificationSettingsException(
        'Could not schedule the reminder: ${error.message}',
      );
    }

    if (preferences.enabled) {
      for (final weekday in preferences.weekdays.toSet()) {
        await _recordOnce(
          'reminder-$weekday-${preferences.reminderMinutesSinceMidnight}',
          type: 'reminder',
          title: 'Breakfast reminder scheduled',
          body: 'A reminder is set for ${_weekdayName(weekday)} '
              'at ${preferences.reminderTime}.',
        );
      }
    }
  }

  Future<void> recordAchievement(Achievement achievement) async {
    _requireCurrentUser();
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
    final user = _requireCurrentUser();
    try {
      final snapshot = await _historyCollection(user.uid)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();
      return snapshot.docs.map((document) {
        final data = document.data();
        if (data['type'] is! String ||
            data['title'] is! String ||
            data['body'] is! String) {
          throw const NotificationSettingsException(
            'A notification history record has an invalid format.',
          );
        }
        final createdAt = data['createdAt'];
        return NotificationHistoryRecord(
          id: document.id,
          type: data['type'] as String,
          title: data['title'] as String,
          body: data['body'] as String,
          createdAt:
              createdAt is Timestamp ? createdAt.toDate() : null,
        );
      }).toList(growable: false);
    } on FirebaseException catch (error) {
      throw NotificationSettingsException(_messageFor(error.code));
    }
  }

  Future<void> clearHistory() async {
    final user = _requireCurrentUser();
    try {
      final collection = _historyCollection(user.uid);
      while (true) {
        final snapshot = await collection.limit(400).get();
        if (snapshot.docs.isEmpty) {
          return;
        }
        final batch = _database.batch();
        for (final document in snapshot.docs) {
          batch.delete(document.reference);
        }
        await batch.commit();
        if (snapshot.docs.length < 400) {
          return;
        }
      }
    } on FirebaseException catch (error) {
      throw NotificationSettingsException(_messageFor(error.code));
    }
  }

  Future<bool> _recordOnce(
    String id, {
    required String type,
    required String title,
    required String body,
  }) async {
    final uid = _requireCurrentUser().uid;
    final reference = _historyCollection(uid).doc(id);
    try {
      return _database.runTransaction((transaction) async {
        final existing = await transaction.get(reference);
        if (existing.exists) {
          return false;
        }
        transaction.set(reference, {
          'type': type,
          'title': title,
          'body': body,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return true;
      });
    } on FirebaseException catch (error) {
      throw NotificationSettingsException(_messageFor(error.code));
    }
  }

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) =>
      _database.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _historyCollection(String uid) =>
      _userDocument(uid).collection('notificationHistory');

  User _requireCurrentUser() {
    if (!FirebaseService.isInitialized) {
      throw const NotificationSettingsException(
        'Firebase is not configured. Configure Firebase to manage notifications.',
      );
    }
    final user = _auth.currentUser;
    if (user == null) {
      throw const NotificationSettingsException(
        'Sign in to manage notification preferences.',
      );
    }
    return user;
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

  String _messageFor(String code) => switch (code) {
        'permission-denied' =>
          'Firebase rules prevented this notification operation.',
        'unavailable' || 'network-request-failed' =>
          'This operation needs a network connection. Try again when online.',
        _ => 'We could not update notification settings. Please try again.',
      };
}

class NotificationSettingsException implements Exception {
  const NotificationSettingsException(this.message);

  final String message;

  @override
  String toString() => message;
}
