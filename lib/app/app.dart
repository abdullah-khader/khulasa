
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import '../shared/widgets/khulasa_logo.dart';

class KhulasaApp extends StatelessWidget {
  const KhulasaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Khulasa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,

      home: const Scaffold(
        body: Center(
          child: KhulasaLogo(),
        ),
      ),
    );
  }
}
