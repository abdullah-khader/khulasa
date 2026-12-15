import 'package:flutter/material.dart';

class KhulasaLogo extends StatelessWidget {
  final double width;

  const KhulasaLogo({
    super.key,
    this.width = 220,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark =
        Theme.of(context).brightness == Brightness.dark;

    final String logoPath = isDark
        ? 'assets/images/logos/khulasa-logo-horizontal-on-dark.png'
        : 'assets/images/logos/khulasa-logo-horizontal-on-light.png';

    return Image.asset(
      logoPath,
      width: width,
      fit: BoxFit.contain,
    );
  }
}
