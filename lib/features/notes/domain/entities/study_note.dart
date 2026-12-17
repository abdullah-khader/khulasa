class StudyNote {
  final String id;
  final String authorId;
  final String title;
  final String description;
  final String filePath;
  final String fileType;
  final double averageRating;
  final int ratingCount;

  const StudyNote({
    required this.id,
    required this.authorId,
    required this.title,
    required this.description,
    required this.filePath,
    required this.fileType,
    required this.averageRating,
    required this.ratingCount,
  });
}
