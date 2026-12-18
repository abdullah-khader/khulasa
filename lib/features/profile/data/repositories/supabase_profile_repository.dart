import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  final SupabaseClient _client;

  SupabaseProfileRepository(this._client);

  // Fetch user favorites
  Future<List<Map<String, dynamic>>> _getFavoriteRows(String userId) async {
    return await _client
        .from('note_favorites')
        .select('notes!inner(id, title, course_id, status, courses(name))')
        .eq('user_id', userId)
        .eq('notes.status', 'published')
        .order('created_at', ascending: false);
  }

  @override
  Future<List<ProfileNote>> getFavorites() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw StateError('Authentication required');
    }

    final rows = await _getFavoriteRows(user.id);

    if (_client.auth.currentUser?.id != user.id) {
      throw StateError('Session changed');
    }

    return rows.map(_mapFavorite).toList();
  }

  @override
  Future<UserProfile> getProfile() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw StateError('Authentication required');
    }

    final results = await Future.wait<List<Map<String, dynamic>>>([
      _client
          .from('profiles')
          .select('id, full_name, university_id, college_id')
          .eq('id', user.id),

      _client.from('universities').select('id, name').order('name'),

      _client.from('colleges').select('id, university_id, name').order('name'),

      _client
          .from('notes')
          .select('id, title, course_id, status, courses(name)')
          .eq('author_id', user.id)
          .order('created_at', ascending: false),

      _getFavoriteRows(user.id),
    ]);

    if (_client.auth.currentUser?.id != user.id) {
      throw StateError('Session changed');
    }

    final profile = results[0].single;

    final universities = results[1].map((row) {
      return University(id: row['id'] as String, name: row['name'] as String);
    }).toList();

    final colleges = results[2].map((row) {
      return College(
        id: row['id'] as String,
        universityId: row['university_id'] as String,
        name: row['name'] as String,
      );
    }).toList();

    final notes = results[3].map(_mapNote).toList();

    final favorites = results[4].map(_mapFavorite).toList();

    return UserProfile(
      id: profile['id'] as String,
      fullName: profile['full_name'] as String,
      email: user.email ?? '',
      universityId: profile['university_id'] as String?,
      collegeId: profile['college_id'] as String?,
      universities: universities,
      colleges: colleges,
      notes: notes,
      favorites: favorites,
    );
  }

  ProfileNote _mapFavorite(Map<String, dynamic> row) {
    final note = row['notes'] as Map<String, dynamic>;

    return _mapNote(note);
  }

  ProfileNote _mapNote(Map<String, dynamic> row) {
    final course = row['courses'] as Map<String, dynamic>?;

    return ProfileNote(
      id: row['id'] as String,
      title: row['title'] as String,
      courseId: row['course_id'] as String,
      courseName: course?['name'] as String? ?? 'المقرر',
      status: row['status'] as String,
    );
  }

  @override
  Future<void> updateProfile({
    required String userId,
    required String fullName,
    required String? universityId,
    required String? collegeId,
  }) async {
    if (_client.auth.currentUser?.id != userId) {
      throw StateError('Authentication required');
    }

    if (fullName.trim().isEmpty) {
      throw ArgumentError('Invalid full name');
    }

    if (universityId == null && collegeId != null) {
      throw ArgumentError('University required');
    }

    final result = await _client
        .from('profiles')
        .update({
          'full_name': fullName.trim(),
          'university_id': universityId,
          'college_id': collegeId,
        })
        .eq('id', userId)
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw StateError('Profile cannot be updated');
    }
  }
}
