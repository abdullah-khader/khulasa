import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../validation/auth_validators.dart';
import '../widgets/auth_layout.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AuthLayout(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Back button
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IconButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/login');
                  }
                },
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.surface,
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  side: BorderSide(color: theme.colorScheme.outline),
                ),
                tooltip: 'رجوع',
                icon: const BackButtonIcon(),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Highlighted screen title
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                Text('استعادة', style: theme.textTheme.headlineLarge),
                Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 5,
                      height: 10,
                      child: Container(color: AppColors.accent),
                    ),
                    Text('كلمة المرور', style: theme.textTheme.headlineLarge),
                  ],
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            // Screen description
            Text(
              'أدخل بريدك الإلكتروني لاستعادة كلمة المرور.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: AppSpacing.xxl),

            // Email label
            Text('البريد الإلكتروني', style: theme.textTheme.labelLarge),

            const SizedBox(height: AppSpacing.sm),

            // Email field
            TextFormField(
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'student@gmail.com',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: AuthValidators.email,
            ),

            const SizedBox(height: AppSpacing.xxl),

            // Reset password button
            FilledButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم التحقق من صيغة البريد الإلكتروني'),
                    ),
                  );
                }
              },
              child: const Text('إرسال رابط الاستعادة'),
            ),

            const SizedBox(height: AppSpacing.md),

            // Return to login
            TextButton(
              onPressed: () {
                context.go('/login');
              },
              child: const Text('العودة لتسجيل الدخول'),
            ),
          ],
        ),
      ),
    );
  }
}
