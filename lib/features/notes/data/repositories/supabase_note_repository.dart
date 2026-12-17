import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/study_note.dart';
import '../../domain/repositories/note_repository.dart';

class SupabaseNoteRepository implements NoteRepository {
  final SupabaseClient _client;

  SupabaseNoteRepository(this._client);

  static const _bucket = 'study-notes';

  static const _mimeTypes = {
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
  };

  @override
  Future<List<StudyNote>> getNotes(String courseId) async {
    final rows = await _client
        .from('notes')
        .select('id, title, description, file_path, file_type')
        .eq('course_id', courseId)
        .eq('status', 'published')
        .order('created_at', ascending: false);

    return rows.map((row) {
      return StudyNote(
        id: row['id'] as String,
        title: row['title'] as String,
        description: row['description'] as String,
        filePath: row['file_path'] as String,
        fileType: row['file_type'] as String,
      );
    }).toList();
  }

  @override
  Future<void> publishNote({
    required String courseId,
    required String title,
    required String description,
    required String fileType,
    required Uint8List bytes,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw StateError('Authentication required');
    }

    final mimeType = _mimeTypes[fileType];

    if (mimeType == null) {
      throw ArgumentError('Unsupported file type');
    }

    if (bytes.isEmpty || bytes.length > 20 * 1024 * 1024) {
      throw ArgumentError('Invalid file size');
    }

    final fileId = const Uuid().v4();
    final filePath = '${user.id}/$fileId.$fileType';

    final storage = _client.storage.from(_bucket);

    await storage.uploadBinary(
      filePath,
      bytes,
      fileOptions: FileOptions(contentType: mimeType, upsert: false),
    );

    try {
      await _client.from('notes').insert({
        'course_id': courseId,
        'author_id': user.id,
        'title': title.trim(),
        'description': description.trim(),
        'file_path': filePath,
        'file_type': fileType,
      });
    } on PostgrestException catch (error) {
      final code = error.code ?? '';

      // Clean up after a confirmed database rejection.
      if (code.startsWith('22') || code.startsWith('23') || code == '42501') {
        try {
          await storage.remove([filePath]);
        } catch (_) {
          // Best-effort cleanup.
        }
      }

      rethrow;
    }
  }

  @override
  Future<String> getFileUrl(String filePath) {
    return _client.storage.from(_bucket).createSignedUrl(filePath, 300);
  }
}
