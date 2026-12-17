class NoteComment {
  final String id;
  final String userId;
  final String content;

  const NoteComment({
    required this.id,
    required this.userId,
    required this.content,
  });
}

class NoteInteractions {
  final int? myRating;
  final bool isFavorite;
  final List<NoteComment> comments;

  const NoteInteractions({
    required this.myRating,
    required this.isFavorite,
    required this.comments,
  });
}
