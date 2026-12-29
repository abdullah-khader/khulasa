import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/authentication/domain/repositories/auth_repository.dart';
import '../features/authentication/presentation/controllers/auth_controller.dart';
import '../features/courses/domain/repositories/course_repository.dart';
import '../features/notes/domain/repositories/note_repository.dart';
import '../features/profile/domain/repositories/profile_repository.dart';
import '../features/quizzes/domain/repositories/quiz_repository.dart';
import 'navigation/app_router.dart';
import '../shared/widgets/khulasa_motion.dart';
import '../features/quizzes/presentation/controllers/quiz_availability.dart';

class KhulasaApp extends StatefulWidget {
  final AuthRepository authRepository;
  final CourseRepository courseRepository;
  final NoteRepository noteRepository;
  final ProfileRepository profileRepository;
  final QuizRepository? quizRepository;

  const KhulasaApp({
    super.key,
    required this.authRepository,
    required this.courseRepository,
    required this.noteRepository,
    required this.profileRepository,
    this.quizRepository,
  });

  @override
  State<KhulasaApp> createState() => _KhulasaAppState();
}

class _KhulasaAppState extends State<KhulasaApp> {
  late final AuthController _authController;
  late final GoRouter _router;
  late final QuizAvailability _quizAvailability;

  @override
  void initState() {
    super.initState();

    _authController = AuthController(widget.authRepository);

    _quizAvailability = QuizAvailability(widget.quizRepository);
    _router = AppRouter.create(
      authController: _authController,
      courseRepository: widget.courseRepository,
      noteRepository: widget.noteRepository,
      profileRepository: widget.profileRepository,
      quizRepository: widget.quizRepository,
      quizAvailability: _quizAvailability,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _quizAvailability.dispose();
    _authController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KhulasaThemeHost(
      builder: (context, mode) => MaterialApp.router(
        title: 'خُلاصة',
        debugShowCheckedModeBanner: false,

        theme: polishKhulasaTheme(AppTheme.light),
        darkTheme: polishKhulasaTheme(AppTheme.dark),
        themeMode: mode,
        themeAnimationDuration: Duration.zero,

        locale: const Locale('ar'),

        supportedLocales: const [Locale('ar')],

        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],

        routerConfig: _router,
      ),
    );
  }
}
