abstract final class QuizUrlValidator {
  static final RegExp _pattern = RegExp(
    r'https://claude\.ai/(?:'
    r'artifact/[A-Za-z0-9]{22}|'
    r'public/artifacts/[0-9a-f]{8}'
    r'(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}'
    r')',
  );

  static String? normalize(String input) {
    final url = input.trim();

    if (url.isEmpty || url.length > 128) {
      return null;
    }

    final match = _pattern.matchAsPrefix(url);

    if (match == null || match.end != url.length) {
      return null;
    }

    return url;
  }

  static bool isValid(String input) {
    return normalize(input) != null;
  }
}
