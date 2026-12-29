class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.userId,
    required this.date,
    required this.name,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
    this.imagePath,
  });

  final String id;
  final String userId;
  final DateTime date;
  final String name;
  final String description;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? imagePath;
}
