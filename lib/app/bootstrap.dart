import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/supabase_config.dart';
import '../features/authentication/data/repositories/supabase_auth_repository.dart';
import '../features/courses/data/repositories/supabase_course_repository.dart';
import '../features/notes/data/repositories/supabase_note_repository.dart';
import '../features/profile/data/repositories/supabase_profile_repository.dart';
import '../features/quizzes/data/repositories/supabase_quiz_repository.dart';
import '../features/quizzes/quiz_config.dart';
import 'app.dart';

Future<KhulasaApp> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  SupabaseConfig.validate();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  final client = Supabase.instance.client;

  final authRepository = SupabaseAuthRepository(client);
  final courseRepository = SupabaseCourseRepository(client);
  final noteRepository = SupabaseNoteRepository(client);
  final profileRepository = SupabaseProfileRepository(client);

  return KhulasaApp(
    authRepository: authRepository,
    courseRepository: courseRepository,
    noteRepository: noteRepository,
    profileRepository: profileRepository,

    quizRepository: QuizConfig.enabled ? SupabaseQuizRepository(client) : null,
  );
}
