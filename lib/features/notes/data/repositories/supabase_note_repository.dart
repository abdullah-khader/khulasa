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
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Future<List<StudyNote>> getNotes(String courseId) async {
    final rows = await _client
        .from('notes')
        .select('id, author_id, title, description, file_path, file_type')
        .eq('course_id', courseId)
        .eq('status', 'published')
        .order('created_at', ascending: false);

    return rows.map((row) {
      return StudyNote(
        id: row['id'] as String,
        authorId: row['author_id'] as String,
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
    final userId = currentUserId;

    if (userId == null) {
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
    final filePath = '$userId/$fileId.$fileType';

    final storage = _client.storage.from(_bucket);

    await storage.uploadBinary(
      filePath,
      bytes,
      fileOptions: FileOptions(contentType: mimeType, upsert: false),
    );

    try {
      await _client.from('notes').insert({
        'course_id': courseId,
        'author_id': userId,
        'title': title.trim(),
        'description': description.trim(),
        'file_path': filePath,
        'file_type': fileType,
      });
    } on PostgrestException catch (error) {
      final code = error.code ?? '';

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
  Future<void> updateNote({
    required String noteId,
    required String title,
    required String description,
  }) async {
    final userId = currentUserId;

    if (userId == null) {
      throw StateError('Authentication required');
    }

    final result = await _client
        .from('notes')
        .update({'title': title.trim(), 'description': description.trim()})
        .eq('id', noteId)
        .eq('author_id', userId)
        .eq('status', 'published')
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw StateError('Note cannot be updated');
    }
  }

  @override
  Future<bool> deleteNote(String noteId) async {
    final userId = currentUserId;

    if (userId == null) {
      throw StateError('Authentication required');
    }

    final deletedNote = await _client
        .from('notes')
        .delete()
        .eq('id', noteId)
        .eq('author_id', userId)
        .select('file_path')
        .maybeSingle();

    if (deletedNote == null) {
      throw StateError('Note cannot be deleted');
    }

    final filePath = deletedNote['file_path'] as String;

    try {
      final removed = await _client.storage.from(_bucket).remove([filePath]);

      return removed.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> getFileUrl(String filePath) {
    return _client.storage.from(_bucket).createSignedUrl(filePath, 300);
  }
}
