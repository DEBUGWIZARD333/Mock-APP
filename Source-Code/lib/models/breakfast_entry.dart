class BreakfastEntry {
  const BreakfastEntry({
    required this.userId,
    required this.date,
    required this.completedAt,
  });

  final String userId;
  final DateTime date;
  final DateTime completedAt;
}
