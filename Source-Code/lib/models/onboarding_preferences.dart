class OnboardingPreferences {
  const OnboardingPreferences({
    required this.name,
    this.reminderMinutesSinceMidnight,
    this.weeklyBreakfastGoal,
  });

  final String name;
  final int? reminderMinutesSinceMidnight;
  final int? weeklyBreakfastGoal;

  Map<String, Object?> toFirestore({String? nameOverride}) {
    final reminderMinutes = reminderMinutesSinceMidnight;
    final reminderTime = reminderMinutes == null
        ? null
        : '${(reminderMinutes ~/ 60).toString().padLeft(2, '0')}:'
              '${(reminderMinutes % 60).toString().padLeft(2, '0')}';

    return {
      'name': (nameOverride ?? name).trim(),
      'preferredBreakfastReminderTime': reminderTime,
      'weeklyBreakfastGoal': weeklyBreakfastGoal,
      'onboardingCompleted': true,
    };
  }
}
