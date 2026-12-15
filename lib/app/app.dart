import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'navigation/app_router.dart';

class KhulasaApp extends StatelessWidget {
  const KhulasaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Khulasa',
      debugShowCheckedModeBanner: false,

      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,

      routerConfig: AppRouter.router,
    );
  }
}
