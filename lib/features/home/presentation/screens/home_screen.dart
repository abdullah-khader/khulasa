import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/khulasa_logo.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';

class HomeScreen extends StatelessWidget {
  final AuthController authController;

  const HomeScreen({super.key, required this.authController});

  Future<void> _signOut(BuildContext context) async {
    final result = await authController.signOut();

    if (!context.mounted) return;

    if (!result) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authController.hasSession
                ? 'تعذر تسجيل الخروج، يرجى المحاولة مرة أخرى.'
                : 'تم إنهاء الجلسة محليًا، لكن تعذر إكمال الطلب.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KhulasaLogo(),

              const SizedBox(height: AppSpacing.xxl),

              ListenableBuilder(
                listenable: authController,
                builder: (context, child) {
                  final isLoading = authController.isLoading;

                  if (authController.hasSession) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('أنت مسجل الدخول'),

                        const SizedBox(height: AppSpacing.lg),

                        OutlinedButton(
                          onPressed: isLoading ? null : () => _signOut(context),
                          child: isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('تسجيل الخروج'),
                        ),
                      ],
                    );
                  }

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('أنت تتصفح كزائر'),

                      const SizedBox(height: AppSpacing.lg),

                      FilledButton(
                        onPressed: isLoading
                            ? null
                            : () {
                                context.push('/login');
                              },
                        child: const Text('تسجيل الدخول'),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
