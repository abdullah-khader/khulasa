import 'package:go_router/go_router.dart';

import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/authentication/presentation/controllers/auth_controller.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/forgot_password_screen.dart';
import '../../features/authentication/presentation/screens/register_screen.dart';
import 'route_error_screen.dart';

class AppRouter {
  static GoRouter create({required AuthController authController}) {
    return GoRouter(
      refreshListenable: authController,

      redirect: (context, state) {
        final hasSession = authController.hasSession;
        final path = state.matchedLocation;

        final isAuthRoute =
            path == '/login' ||
            path == '/register' ||
            path == '/forgot-password';

        if (hasSession && isAuthRoute) {
          return '/';
        }

        return null;
      },

      errorBuilder: (context, state) => const RouteErrorScreen(),

      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              HomeScreen(authController: authController),
        ),

        GoRoute(
          path: '/login',
          builder: (context, state) =>
              LoginScreen(authController: authController),
        ),

        GoRoute(
          path: '/forgot-password',
          builder: (context, state) => const ForgotPasswordScreen(),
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
