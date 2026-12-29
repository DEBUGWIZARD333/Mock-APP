class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.joinedAt,
    this.photoPath,
  });

  final String uid;
  final String name;
  final String email;
  final DateTime? joinedAt;
  final String? photoPath;
}
