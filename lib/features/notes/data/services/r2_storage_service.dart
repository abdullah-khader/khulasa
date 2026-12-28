import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class R2StorageService {
  final SupabaseClient _client;

  R2StorageService(this._client);

  static const String _baseUrl = String.fromEnvironment('STORAGE_WORKER_URL');

  // Upload file

  Future<String> uploadFile({
    required Stream<List<int>> fileStream,
    required int fileSize,
    required String fileType,
    required String mimeType,
    required Future<void> abortTrigger,
  }) async {
    final session = _client.auth.currentSession;

    if (session == null) {
      throw const StorageUploadException('يرجى تسجيل الدخول لرفع الملخص.');
    }

    if (_baseUrl.isEmpty) {
      throw const StorageUploadException('خدمة التخزين غير متاحة حاليًا.');
    }

    final uri = Uri.parse(_baseUrl)
        .replace(path: '/files', queryParameters: {'type': fileType});

   final request = _FileUploadRequest(
  uri: uri,
  fileStream: fileStream,
  fileSize: fileSize,
  abortTrigger: abortTrigger,
);

    request.headers.addAll({
      'Authorization': 'Bearer ${session.accessToken}',
      'Content-Type': mimeType,
    });

    final client = http.Client();

    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(minutes: 3));

      switch (response.statusCode) {
        case 201:
          final data = jsonDecode(response.body);

          if (data is! Map<String, dynamic> ||
              data['uploaded'] != true ||
              data['filePath'] is! String) {
            throw const StorageUploadException('استجابة التخزين غير صالحة.');
          }

          return data['filePath'] as String;

        case 400:
          throw const StorageUploadException('بيانات الملف غير صالحة.');

        case 401:
          throw const StorageUploadException(
            'تعذر التحقق من جلستك، يرجى تسجيل الدخول مجددًا.',
          );

        case 403:
          throw const StorageUploadException('ليس لديك صلاحية لرفع الملفات.');

        case 413:
          throw const StorageUploadException(
            'حجم الملف يتجاوز الحد الأقصى وهو 20 ميجابايت.',
          );

        case 415:
          throw const StorageUploadException(
            'نوع الملف غير مدعوم أو محتواه غير صالح.',
          );

        case 429:
          throw const StorageUploadException(
            'تجاوزت عدد محاولات الرفع المسموحة، حاول بعد دقيقة.',
          );

        case 500:
        case 502:
        case 503:
          throw const StorageUploadException(
            'الخدمة غير متاحة مؤقتًا، حاول لاحقًا.',
          );

        default:
          throw const StorageUploadException(
            'تعذر رفع الملف، يرجى المحاولة مرة أخرى.',
          );
      }
    } finally {
      client.close();
    }
  }

  // Get file URL

  String getFileUrl(String filePath) {
    return Uri.parse(_baseUrl)
        .replace(path: '/files', queryParameters: {'path': filePath})
        .toString();
  }

  // Delete file

  Future<bool> deleteFile(String filePath) async {
    final session = _client.auth.currentSession;

    if (session == null) {
      throw StateError('Authentication required');
    }

    final response = await http
        .delete(
          Uri.parse(getFileUrl(filePath)),
          headers: {'Authorization': 'Bearer ${session.accessToken}'},
        )
        .timeout(const Duration(seconds: 30));

    return response.statusCode == 200;
  }
}

// Streaming upload request

class _FileUploadRequest extends http.BaseRequest with http.Abortable {
  final Stream<List<int>> _fileStream;

  @override
  final Future<void> abortTrigger;

  _FileUploadRequest({
    required Uri uri,
    required this._fileStream,
    required int fileSize,
    required this.abortTrigger,
  }) : super('POST', uri) {
    contentLength = fileSize;
  }

  @override
  http.ByteStream finalize() {
    super.finalize();

    return http.ByteStream(_fileStream);
  }
}

// Custom upload exception

class StorageUploadException implements Exception {
  final String message;

  const StorageUploadException(this.message);

  @override
  String toString() => message;
}
