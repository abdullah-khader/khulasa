import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/note_interactions.dart';
import '../../domain/entities/study_note.dart';
import '../../domain/repositories/note_repository.dart';
import '../services/r2_storage_service.dart';


import 'dart:async';

class SupabaseNoteRepository implements NoteRepository {
  final SupabaseClient _client;
  final R2StorageService _storage;

  SupabaseNoteRepository(this._client) : _storage = R2StorageService(_client);

  static const _bucket = 'study-notes';

  static const _mimeTypes = {
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
  };

  static const _noteFields =
      'id, author_id, title, description, '
      'file_path, file_type, average_rating, rating_count';

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  String _requireUser() {
    final userId = currentUserId;

    if (userId == null) {
      throw StateError('Authentication required');
    }

    return userId;
  }

  StudyNote _mapNote(Map<String, dynamic> row) {
    return StudyNote(
      id: row['id'] as String,
      authorId: row['author_id'] as String,
      title: row['title'] as String,
      description: row['description'] as String,
      filePath: row['file_path'] as String,
      fileType: row['file_type'] as String,
      averageRating: (row['average_rating'] as num).toDouble(),
      ratingCount: (row['rating_count'] as num).toInt(),
    );
  }

  @override
  Future<List<StudyNote>> getNotes(String courseId) async {
    final rows = await _client
        .from('published_notes_with_ratings')
        .select(_noteFields)
        .eq('course_id', courseId)
        .order('average_rating', ascending: false)
        .order('created_at', ascending: false);

    return rows.map(_mapNote).toList();
  }

  @override
  Future<StudyNote> getNote(String noteId) async {
    final row = await _client
        .from('published_notes_with_ratings')
        .select(_noteFields)
        .eq('id', noteId)
        .maybeSingle();

    if (row == null) {
      throw StateError('Note is unavailable');
    }

    return _mapNote(row);
  }

  @override
  Future<void> publishNote({
    required String courseId,
    required String title,
    required String description,
    required String fileType,
    required Stream<List<int>> fileStream,
    required int fileSize,
    required Completer<void> cancelUpload,
    required void Function() onUploadFinished,
  }) async {
    final userId = _requireUser();

    final mimeType = _mimeTypes[fileType];

    if (mimeType == null) {
      throw ArgumentError('Unsupported file type');
    }

    if (fileSize <= 0 || fileSize > 20 * 1024 * 1024) {
      throw ArgumentError('Invalid file size');
    }

    final filePath = await _storage.uploadFile(
      fileStream: fileStream,
      fileSize: fileSize,
      fileType: fileType,
      mimeType: mimeType,
      abortTrigger: cancelUpload.future,
    );

    if (cancelUpload.isCompleted) {
      try {
        await _storage.deleteFile(filePath);
      } catch (_) {
        // Best-effort cleanup.
      }

      throw const StorageUploadException('تم إلغاء رفع الملف.');
    }

    onUploadFinished();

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
          await _storage.deleteFile(filePath);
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
    final userId = _requireUser();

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
    final userId = _requireUser();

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
      if (filePath.split('/').last.startsWith('r2-')) {
        return await _storage.deleteFile(filePath);
      }

      final removed = await _client.storage.from(_bucket).remove([filePath]);

      return removed.isNotEmpty;
} catch (error) {
  return false;
}
  }

  @override
  @override
  Future<String> getFileUrl(String filePath) async {
    if (filePath.split('/').last.startsWith('r2-')) {
      return _storage.getFileUrl(filePath);
    }

    return _client.storage.from(_bucket).createSignedUrl(filePath, 300);
  }

  @override
  Future<NoteInteractions> getInteractions(String noteId) async {
    final userId = currentUserId;

    final results = await Future.wait<List<Map<String, dynamic>>>([
      _client
          .from('note_comments')
          .select('id, user_id, content')
          .eq('note_id', noteId)
          .order('created_at', ascending: false)
          .limit(100),

      if (userId != null)
        _client
            .from('note_ratings')
            .select('score')
            .eq('note_id', noteId)
            .eq('user_id', userId)
      else
        Future.value(<Map<String, dynamic>>[]),

      if (userId != null)
        _client
            .from('note_favorites')
            .select('note_id')
            .eq('note_id', noteId)
            .eq('user_id', userId)
      else
        Future.value(<Map<String, dynamic>>[]),
    ]);

    if (currentUserId != userId) {
      throw StateError('Session changed');
    }

    final comments = results[0].map((row) {
      return NoteComment(
        id: row['id'] as String,
        userId: row['user_id'] as String,
        content: row['content'] as String,
      );
    }).toList();

    return NoteInteractions(
      myRating: results[1].isEmpty
          ? null
          : (results[1].first['score'] as num).toInt(),
      isFavorite: results[2].isNotEmpty,
      comments: comments,
    );
  }

  @override
  Future<void> rateNote(String noteId, int score) async {
    final userId = _requireUser();

    if (score < 1 || score > 5) {
      throw ArgumentError('Invalid rating');
    }

    final updated = await _client
        .from('note_ratings')
        .update({'score': score})
        .eq('note_id', noteId)
        .eq('user_id', userId)
        .select('note_id');

    if (updated.isNotEmpty) return;

    await _client.from('note_ratings').insert({
      'note_id': noteId,
      'user_id': userId,
      'score': score,
    });
  }

  @override
  Future<void> setFavorite(String noteId, bool isFavorite) async {
    final userId = _requireUser();

    if (isFavorite) {
      try {
        await _client.from('note_favorites').insert({
          'note_id': noteId,
          'user_id': userId,
        });
      } on PostgrestException catch (error) {
        if (error.code != '23505') rethrow;
      }
    } else {
      await _client
          .from('note_favorites')
          .delete()
          .eq('note_id', noteId)
          .eq('user_id', userId);
    }
  }

  @override
  Future<void> addComment(String noteId, String content) async {
    final userId = _requireUser();

    final trimmed = content.trim();

    if (trimmed.isEmpty || trimmed.runes.length > 500) {
      throw ArgumentError('Invalid comment');
    }

    await _client.from('note_comments').insert({
      'note_id': noteId,
      'user_id': userId,
      'content': trimmed,
    });
  }

  @override
  Future<void> deleteComment(String commentId) async {
    final userId = _requireUser();

    final deleted = await _client
        .from('note_comments')
        .delete()
        .eq('id', commentId)
        .eq('user_id', userId)
        .select('id')
        .maybeSingle();

    if (deleted == null) {
      throw StateError('Comment cannot be deleted');
    }
  }
}
