abstract final class QuizConfig {
  static const bool enabled = bool.fromEnvironment(
    'QUIZZES_ENABLED',
    defaultValue: false,
  );
}
