import 'package:flutter/material.dart';

import '../../../../shared/widgets/khulasa_logo.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(child: Center(child: KhulasaLogo())),
    );
  }
}
