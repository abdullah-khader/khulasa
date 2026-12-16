import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/authentication/domain/repositories/auth_repository.dart';
import '../features/authentication/presentation/controllers/auth_controller.dart';
import 'navigation/app_router.dart';

class KhulasaApp extends StatefulWidget {
  final AuthRepository authRepository;

  const KhulasaApp({super.key, required this.authRepository});

  @override
  State<KhulasaApp> createState() => _KhulasaAppState();
}

class _KhulasaAppState extends State<KhulasaApp> {
  late final AuthController _authController;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    _authController = AuthController(widget.authRepository);

    _router = AppRouter.create(authController: _authController);
  }

  @override
  void dispose() {
    _router.dispose();
    _authController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'خُلاصة',
      debugShowCheckedModeBanner: false,

      // Theme
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,

      // Localization
      locale: const Locale('ar'),

      supportedLocales: const [Locale('ar')],

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // Navigation
      routerConfig: _router,
    );
  }
}
