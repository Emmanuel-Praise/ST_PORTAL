class Announcement {
  final int id;
  final String title;
  final String message;
  final String authorName;
  final int authorId;
  final DateTime datePosted;
  final String faculty;

  Announcement({
    required this.id,
    required this.title,
    required this.message,
    required this.authorName,
    required this.authorId,
    required this.datePosted,
    required this.faculty,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'],
      title: json['title'],
      message: json['message'],
      authorName: json['author_name'] ?? 'Dean',
      authorId: json['author'],
      datePosted: DateTime.parse(json['date_posted']),
      faculty: json['faculty'] ?? 'Faculty',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'message': message,
      'faculty': faculty,
    };
  }
}