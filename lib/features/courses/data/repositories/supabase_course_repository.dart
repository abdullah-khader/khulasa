import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';

class SupabaseCourseRepository implements CourseRepository {
  final SupabaseClient _client;

  SupabaseCourseRepository(this._client);

  @override
  Future<List<Course>> getCourses() async {
    final rows = await _client
        .from('courses')
        .select('id, college_id, name, code')
        .order('name');

    return rows.map((row) {
      return Course(
        id: row['id'] as String,
        collegeId: row['college_id'] as String,
        name: row['name'] as String,
        code: row['code'] as String,
      );
    }).toList();
  }
}
