import 'dart:typed_data';

import '../entities/study_note.dart';

abstract class NoteRepository {
  Future<List<StudyNote>> getNotes(String courseId);

  Future<void> publishNote({
    required String courseId,
    required String title,
    required String description,
    required String fileType,
    required Uint8List bytes,
  });

  Future<String> getFileUrl(String filePath);
}
