import '../entities/note_interactions.dart';
import '../entities/study_note.dart';

import 'dart:async';

abstract class NoteRepository {
  String? get currentUserId;

  Future<List<StudyNote>> getNotes(String courseId);
  Future<StudyNote> getNote(String noteId);

  Future<void> publishNote({
    required String courseId,
    required String title,
    required String description,
    required String fileType,
    required Stream<List<int>> fileStream,
    required int fileSize,
    required Completer<void> cancelUpload,
    required void Function() onUploadFinished,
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
