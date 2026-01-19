class User {
  final String id;
  final String name;
  final String? profileImage;
  final bool isOnline;

  User({
    required this.id,
    required this.name,
    this.profileImage,
    this.isOnline = false,
  });
}