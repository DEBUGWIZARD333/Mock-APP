class Habit {
  const Habit({
    required this.name,
    required this.currentStreak,
    required this.completedToday,
    this.longestStreak = 0,
    this.weeklyCompletionDays = const [],
  });

  final String name;
  final int currentStreak;
  final bool completedToday;
  final int longestStreak;
  final List<bool> weeklyCompletionDays;

  int get weeklyCompletionCount =>
      weeklyCompletionDays.where((completed) => completed).length;

  double get weeklyCompletionRate => weeklyCompletionDays.isEmpty
      ? 0.0
      : weeklyCompletionCount / weeklyCompletionDays.length;
}
