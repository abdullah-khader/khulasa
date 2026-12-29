class Quiz {
  final String id;
  final String courseId;
  final String authorId;
  final String title;
  final String description;
  final String url;
  final DateTime createdAt;

  const Quiz({
    required this.id,
    required this.courseId,
    required this.authorId,
    required this.title,
    required this.description,
    required this.url,
    required this.createdAt,
  });
}
