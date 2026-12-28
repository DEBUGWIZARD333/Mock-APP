class Habit {
  const Habit({
    required this.name,
    required this.currentStreak,
    required this.completedToday,
  });

  final String name;
  final int currentStreak;
  final bool completedToday;
}
