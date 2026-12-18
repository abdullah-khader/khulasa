import 'dart:typed_data';

import '../entities/note_interactions.dart';
import '../entities/study_note.dart';

abstract class NoteRepository {
  String? get currentUserId;

  Future<List<StudyNote>> getNotes(String courseId);
  Future<StudyNote> getNote(String noteId);

  Future<void> publishNote({
    required String courseId,
    required String title,
    required String description,
    required String fileType,
    required Uint8List bytes,
  });

  Future<void> updateNote({
    required String noteId,
    required String title,
    required String description,
  });

  Future<bool> deleteNote(String noteId);

  Future<String> getFileUrl(String filePath);

  Future<NoteInteractions> getInteractions(String noteId);

  Future<void> rateNote(String noteId, int score);

  Future<void> setFavorite(String noteId, bool isFavorite);

  Future<void> addComment(String noteId, String content);

  Future<void> deleteComment(String commentId);
}
