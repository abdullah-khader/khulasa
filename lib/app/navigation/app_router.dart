import 'package:go_router/go_router.dart';

import '../../features/home/presentation/screens/home_screen.dart';
import 'route_error_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    errorBuilder: (context, state) => const RouteErrorScreen(),

    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    ],
  );
}
