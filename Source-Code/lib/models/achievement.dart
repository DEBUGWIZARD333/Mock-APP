class Achievement {
  const Achievement({
    required this.days,
    required this.title,
    required this.description,
  });

  static const milestones = [
    Achievement(days: 3, title: 'Getting Started', description: 'Three days'),
    Achievement(days: 7, title: 'One Week', description: 'Seven days'),
    Achievement(days: 14, title: 'Two Weeks', description: 'Fourteen days'),
    Achievement(days: 30, title: 'One Month', description: 'Thirty days'),
    Achievement(days: 60, title: 'Two Months', description: 'Sixty days'),
    Achievement(days: 100, title: 'Century', description: 'One hundred days'),
  ];

  final int days;
  final String title;
  final String description;

  bool isUnlocked(int longestStreak) => longestStreak >= days;

  static Achievement? nextFor(int longestStreak) {
    for (final achievement in milestones) {
      if (!achievement.isUnlocked(longestStreak)) {
        return achievement;
      }
    }
    return null;
  }
}
