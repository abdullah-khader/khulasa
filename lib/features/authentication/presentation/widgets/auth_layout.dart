import 'package:flutter/material.dart';

import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/khulasa_logo.dart';

class AuthLayout extends StatelessWidget {
  final Widget child;

  const AuthLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveLayout(
          compact: (context) => _buildLayout(isExpanded: false),

          medium: (context) => _buildLayout(isExpanded: false),

          expanded: (context) => _buildLayout(isExpanded: true),
        ),
      ),
    );
  }

  // Responsive authentication layout
  Widget _buildLayout({required bool isExpanded}) {
    return Padding(
      padding: EdgeInsets.all(isExpanded ? AppSpacing.xl : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Authentication content
          Expanded(
            flex: 58,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.pagePadding),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isExpanded ? 440 : 400),
                  child: child,
                ),
              ),
            ),
          ),

          // Branding panel for large screens
          if (isExpanded) ...[
            const SizedBox(width: AppSpacing.xl),

            const Expanded(flex: 42, child: _AuthBrandingPanel()),
          ],
        ],
      ),
    );
  }
}

// Shared branding panel
class _AuthBrandingPanel extends StatelessWidget {
  const _AuthBrandingPanel();

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);

          return ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.bottomSheet),
            child: ColoredBox(
              color: theme.colorScheme.surface,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Decorative background
                  const IgnorePointer(
                    child: CustomPaint(painter: _BrandingGridPainter()),
                  ),

                  // Branding content
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 280,
                            height: 120,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: KhulasaLogo(),
                            ),
                          ),

                          const SizedBox(height: AppSpacing.xxl),

                          Text(
                            'معًا، نتعلّم أكثر.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),

                          const SizedBox(height: AppSpacing.md),

                          Text(
                            'ملخصات جامعية من الطلاب للطلاب',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// Decorative background painter
class _BrandingGridPainter extends CustomPainter {
  const _BrandingGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const double spacing = 40;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1;

    // Vertical lines
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    // Horizontal lines
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final accentPaint = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // Top-right accent
    canvas.drawLine(
      Offset(size.width - 88, 32),
      Offset(size.width - 32, 32),
      accentPaint,
    );

    // Bottom-left accent
    canvas.drawLine(
      Offset(32, size.height - 32),
      Offset(88, size.height - 32),
      accentPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandingGridPainter oldDelegate) {
    return false;
  }
}
