class NotificationHistoryRecord {
  const NotificationHistoryRecord({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime? createdAt;
}
