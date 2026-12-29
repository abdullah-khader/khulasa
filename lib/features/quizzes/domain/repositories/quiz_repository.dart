import '../entities/quiz.dart';

abstract class QuizRepository {
  static const int pageSize = 20;

  String? get currentUserId;

  Future<List<Quiz>> getQuizzes(String courseId, {int offset = 0});

  Future<Quiz?> getQuiz(String quizId);

  Future<void> publishQuiz({
    required String courseId,
    required String title,
    required String description,
    required String url,
  });

  Future<void> deleteQuiz(String quizId);
  Future<bool> isAvailable();
}

class QuizException implements Exception {
  final String message;

  const QuizException(this.message);

  @override
  String toString() => message;
}
