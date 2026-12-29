import 'package:flutter/widgets.dart';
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
import '../../features/profile/presentation/screens/favorites_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/quizzes/domain/repositories/quiz_repository.dart';
import '../../features/quizzes/presentation/screens/course_quizzes_screen.dart';

import 'khulasa_shell.dart';
import 'route_error_screen.dart';
import '../../features/quizzes/presentation/controllers/quiz_availability.dart';

class AppRouter {
  static GoRouter create({
    required AuthController authController,
    required CourseRepository courseRepository,
    required NoteRepository noteRepository,
    required ProfileRepository profileRepository,
    required QuizAvailability quizAvailability,
    QuizRepository? quizRepository,
  }) {
    return GoRouter(
      refreshListenable: Listenable.merge([authController, quizAvailability]),

      redirect: (context, state) {
        final hasSession = authController.hasSession;
        final path = state.uri.path;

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

        final requiresSession =
            path == '/profile' || path == '/favorites' || path == '/upload';

        if (!hasSession && requiresSession) {
          return '/login';
        }

        return null;
      },

      errorBuilder: (context, state) => const RouteErrorScreen(),

      routes: [
        ShellRoute(
          builder: (context, state, child) {
            return KhulasaShell(
              uri: state.uri,
              authController: authController,
              child: child,
            );
          },

          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => HomeScreen(
                authController: authController,
                courseRepository: courseRepository,
              ),
            ),

            GoRoute(
              path: '/search',
              builder: (context, state) => HomeScreen(
                authController: authController,
                courseRepository: courseRepository,
                mode: CourseListMode.search,
              ),
            ),

            GoRoute(
              path: '/upload',
              builder: (context, state) => HomeScreen(
                authController: authController,
                courseRepository: courseRepository,
                mode: CourseListMode.upload,
                noteRepository: noteRepository,
              ),
            ),

            // Course notes and quizzes
            GoRoute(
              path: '/courses/:courseId',

              redirect: (context, state) {
                quizAvailability.refreshIfStale();

                return null;
              },

              builder: (context, state) => ValueListenableBuilder<bool>(
                valueListenable: quizAvailability,

                builder: (context, available, _) => CourseNotesScreen(
                  courseId: state.pathParameters['courseId']!,

                  courseName:
                      state.uri.queryParameters['name'] ?? 'ملخصات المقرر',

                  courseCode: state.uri.queryParameters['code'],

                  authController: authController,

                  noteRepository: noteRepository,

                  onOpenQuizzes: quizRepository == null || !available
                      ? null
                      : () => context.goNamed(
                          'course-quizzes',

                          pathParameters: {
                            'courseId': state.pathParameters['courseId']!,
                          },

                          queryParameters: state.uri.queryParameters,
                        ),
                ),
              ),

              routes: [
                if (quizRepository != null)
                  GoRoute(
                    path: 'quizzes',
                    name: 'course-quizzes',

                    redirect: (context, state) async {
                      final available = await quizAvailability.check();

                      if (available) return null;

                      final courseId = state.pathParameters['courseId']!;

                      return state.uri
                          .replace(path: '/courses/$courseId')
                          .toString();
                    },

                    builder: (context, state) => CourseQuizzesScreen(
                      key: ValueKey(state.pathParameters['courseId']),

                      courseId: state.pathParameters['courseId']!,

                      courseName: state.uri.queryParameters['name'] ?? 'المقرر',

                      authController: authController,

                      quizRepository: quizRepository,
                    ),
                  ),
              ],
            ),

            GoRoute(
              path: '/profile',
              builder: (context, state) => ProfileScreen(
                authController: authController,
                profileRepository: profileRepository,
              ),
            ),

            GoRoute(
              path: '/favorites',
              builder: (context, state) => FavoritesScreen(
                profileRepository: profileRepository,
                noteRepository: noteRepository,
              ),
            ),
          ],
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
