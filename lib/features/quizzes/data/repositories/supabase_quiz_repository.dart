import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../../domain/validators/quiz_url_validator.dart';

class SupabaseQuizRepository implements QuizRepository {
  @override
  Future<bool> isAvailable() async {
    final row = await _client
        .from('quiz_availability')
        .select('available')
        .single();

    return row['available'] == true;
  }

  final SupabaseClient _client;

  SupabaseQuizRepository(this._client);

  static const String _fields =
      'id, course_id, author_id, title, '
      'description, url, created_at';

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  String _requireUser() {
    final userId = currentUserId;

    if (userId == null) {
      throw const QuizException('يجب تسجيل الدخول أولًا.');
    }

    return userId;
  }

  Quiz _mapQuiz(Map<String, dynamic> row) {
    return Quiz(
      id: row['id'] as String,
      courseId: row['course_id'] as String,
      authorId: row['author_id'] as String,
      title: row['title'] as String,
      description: row['description'] as String? ?? '',
      url: row['url'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }

  // Get published quizzes for a course.

  @override
  Future<List<Quiz>> getQuizzes(String courseId, {int offset = 0}) async {
    if (offset < 0) {
      throw ArgumentError.value(offset, 'offset');
    }

    final rows = await _client
        .from('quizzes')
        .select(_fields)
        .eq('course_id', courseId)
        .eq('status', 'published')
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .range(offset, offset + QuizRepository.pageSize - 1);

    return rows.map(_mapQuiz).toList();
  }

  // Get a single published quiz.

  @override
  Future<Quiz?> getQuiz(String quizId) async {
    final row = await _client
        .from('quizzes')
        .select(_fields)
        .eq('id', quizId)
        .eq('status', 'published')
        .maybeSingle();

    if (row == null) {
      return null;
    }

    return _mapQuiz(row);
  }

  // Publish a new quiz.

  @override
  Future<void> publishQuiz({
    required String courseId,
    required String title,
    required String description,
    required String url,
  }) async {
    _requireUser();

    final validUrl = QuizUrlValidator.normalize(url);

    final cleanTitle = title.trim();
    final cleanDescription = description.trim();

    if (validUrl == null) {
      throw const QuizException('يرجى إدخال رابط كويز صالح من Claude.');
    }

    if (cleanTitle.isEmpty || cleanTitle.runes.length > 100) {
      throw const QuizException('يجب أن يكون العنوان بين 1 و100 حرف.');
    }

    if (cleanDescription.runes.length > 300) {
      throw const QuizException('يجب ألا يتجاوز الوصف 300 حرف.');
    }

    try {
      await _client.from('quizzes').insert({
        'course_id': courseId,
        'title': cleanTitle,
        'description': cleanDescription.isEmpty ? null : cleanDescription,
        'url': validUrl,
      });
    } on PostgrestException catch (error) {
      if (error.message == 'QUIZ_RATE_LIMIT') {
        throw const QuizException('تجاوزت حد النشر المسموح. حاول بعد دقيقة.');
      }

      if (error.code == '23505') {
        throw const QuizException('هذا الكويز مضاف مسبقًا إلى المقرر.');
      }

      if (error.code == '23514') {
        throw const QuizException('بيانات الكويز غير صالحة.');
      }

      if (error.code == '42501') {
        throw const QuizException('لا تملك صلاحية نشر الكويز.');
      }

      throw const QuizException('تعذر نشر الكويز. حاول مرة أخرى.');
    }
  }

  // Delete an owned quiz.

  @override
  Future<void> deleteQuiz(String quizId) async {
    final userId = _requireUser();

    final result = await _client
        .from('quizzes')
        .delete()
        .eq('id', quizId)
        .eq('author_id', userId)
        .eq('status', 'published')
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw const QuizException('لا يمكن حذف هذا الكويز.');
    }
  }
}
