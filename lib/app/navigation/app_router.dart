import 'package:go_router/go_router.dart';

import '../../features/authentication/presentation/controllers/auth_controller.dart';
import '../../features/authentication/presentation/screens/forgot_password_screen.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/register_screen.dart';
import '../../features/courses/domain/repositories/course_repository.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/notes/domain/repositories/note_repository.dart';
import '../../features/notes/presentation/screens/course_notes_screen.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import 'route_error_screen.dart';

class AppRouter {
  static GoRouter create({
    required AuthController authController,
    required CourseRepository courseRepository,
    required NoteRepository noteRepository,
    required ProfileRepository profileRepository,
  }) {
    return GoRouter(
      refreshListenable: authController,

      redirect: (context, state) {
        final hasSession = authController.hasSession;
        final path = state.matchedLocation;

        if (authController.isRecoveringPassword) {
          return path == '/forgot-password' ? null : '/forgot-password';
        }

        final isAuthRoute =
            path == '/login' ||
            path == '/register' ||
            path == '/forgot-password';

        if (hasSession && isAuthRoute) {
          return '/';
        }

        if (!hasSession && path == '/profile') {
          return '/login';
        }

        return null;
      },

      errorBuilder: (context, state) => const RouteErrorScreen(),

      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => HomeScreen(
            authController: authController,
            courseRepository: courseRepository,
          ),
        ),

        GoRoute(
          path: '/courses/:courseId',
          builder: (context, state) => CourseNotesScreen(
            courseId: state.pathParameters['courseId']!,
            courseName: state.uri.queryParameters['name'] ?? 'ملخصات المقرر',
            authController: authController,
            noteRepository: noteRepository,
          ),
        ),

        GoRoute(
          path: '/profile',
          builder: (context, state) => ProfileScreen(
            authController: authController,
            profileRepository: profileRepository,
          ),
        ),

        GoRoute(
          path: '/login',
          builder: (context, state) =>
              LoginScreen(authController: authController),
        ),

        GoRoute(
          path: '/forgot-password',
          builder: (context, state) =>
              ForgotPasswordScreen(authController: authController),
        ),

        GoRoute(
          path: '/register',
          builder: (context, state) =>
              RegisterScreen(authController: authController),
        ),
      ],
    );
  }
}
