class NotificationPreferences {
  const NotificationPreferences({
    this.enabled = false,
    this.reminderMinutesSinceMidnight = 8 * 60,
    this.weekdays = const [1, 2, 3, 4, 5],
  });

  final bool enabled;
  final int reminderMinutesSinceMidnight;
  final List<int> weekdays;

  String get reminderTime {
    final hour = (reminderMinutesSinceMidnight ~/ 60)
        .toString()
        .padLeft(2, '0');
    final minute = (reminderMinutesSinceMidnight % 60)
        .toString()
        .padLeft(2, '0');
    return '$hour:$minute';
  }

  Map<String, Object> toFirestore() => {
        'enabled': enabled,
        'reminderMinutesSinceMidnight': reminderMinutesSinceMidnight,
        'weekdays': weekdays,
      };

  factory NotificationPreferences.fromFirestore(
    Map<String, dynamic>? data,
  ) {
    final minutes = data?['reminderMinutesSinceMidnight'];
    final weekdays = data?['weekdays'];
    return NotificationPreferences(
      enabled: data?['enabled'] is bool ? data!['enabled'] as bool : false,
      reminderMinutesSinceMidnight:
          minutes is int && minutes >= 0 && minutes < 1440
              ? minutes
              : 8 * 60,
      weekdays: weekdays is List
          ? (weekdays
                .whereType<int>()
                .where((day) => day >= 1 && day <= 7)
                .toSet()
                .toList()
              ..sort())
          : const [1, 2, 3, 4, 5],
    );
  }
}
