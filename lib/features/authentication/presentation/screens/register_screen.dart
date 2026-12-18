import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/repositories/auth_repository.dart';
import '../controllers/auth_controller.dart';
import '../validation/auth_validators.dart';
import '../widgets/auth_layout.dart';

class RegisterScreen extends StatefulWidget {
  final AuthController authController;

  const RegisterScreen({super.key, required this.authController});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  Future<void> _register() async {
    final authController = widget.authController;

    if (authController.isLoading) return;

    if (_formKey.currentState?.validate() != true) return;

    FocusScope.of(context).unfocus();

    final result = await authController.signUp(
      fullName: _fullNameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (ModalRoute.of(context)?.isCurrent == false) return;

    if (result == null) {
      if (authController.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر إنشاء الحساب، يرجى المحاولة مرة أخرى.'),
          ),
        );
      }

      return;
    }

    _passwordController.clear();
    _confirmPasswordController.clear();

    switch (result) {
      case SignUpResult.signedIn:
        context.go('/');
        break;

      case SignUpResult.checkEmail:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تحقق من بريدك لتأكيد الحساب. إذا كان لديك حساب بالفعل، سجّل الدخول أو استعد كلمة المرور.',
            ),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      child: ListenableBuilder(
        listenable: widget.authController,
        builder: (context, child) {
          return _buildForm(context, widget.authController.isLoading);
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, bool isLoading) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Back button
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: isLoading
                  ? null
                  : () {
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
              Text('إنشاء', style: theme.textTheme.headlineLarge),
              Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 5,
                    height: 10,
                    child: Container(color: AppColors.accent),
                  ),
                  Text('حساب', style: theme.textTheme.headlineLarge),
                ],
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          Text(
            'انضم إلى خُلاصة وشارك ملخصاتك الدراسية.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: AppSpacing.xxl),

          // Full name
          Text('الاسم الكامل', style: theme.textTheme.labelLarge),

          const SizedBox(height: AppSpacing.sm),

          TextFormField(
            controller: _fullNameController,
            enabled: !isLoading,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'هتان الزهراني',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'يرجى إدخال الاسم الكامل';
              }

              return null;
            },
          ),

          const SizedBox(height: AppSpacing.xl),

          // Email
          Text('البريد الإلكتروني', style: theme.textTheme.labelLarge),

          const SizedBox(height: AppSpacing.sm),

          TextFormField(
            controller: _emailController,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'student@gmail.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: AuthValidators.email,
          ),

          const SizedBox(height: AppSpacing.xl),

          // Password
          Text('كلمة المرور', style: theme.textTheme.labelLarge),

          const SizedBox(height: AppSpacing.sm),

          TextFormField(
            controller: _passwordController,
            enabled: !isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: isLoading
                    ? null
                    : () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                tooltip: _obscurePassword
                    ? 'إظهار كلمة المرور'
                    : 'إخفاء كلمة المرور',
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'يرجى إدخال كلمة المرور';
              }

              if (value.length < 8) {
                return 'يجب ألا تقل كلمة المرور عن 8 أحرف';
              }

              return null;
            },
          ),

          const SizedBox(height: AppSpacing.xl),

          // Confirm password
          Text('تأكيد كلمة المرور', style: theme.textTheme.labelLarge),

          const SizedBox(height: AppSpacing.sm),

          TextFormField(
            controller: _confirmPasswordController,
            enabled: !isLoading,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: isLoading
                    ? null
                    : () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                tooltip: _obscureConfirmPassword
                    ? 'إظهار تأكيد كلمة المرور'
                    : 'إخفاء تأكيد كلمة المرور',
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'يرجى تأكيد كلمة المرور';
              }

              if (value != _passwordController.text) {
                return 'كلمتا المرور غير متطابقتين';
              }

              return null;
            },
          ),

          const SizedBox(height: AppSpacing.xxl),

          // Register button
          FilledButton(
            onPressed: isLoading ? null : _register,
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('إنشاء حساب'),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Login link
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('عندك حساب؟'),
              TextButton(
                onPressed: isLoading
                    ? null
                    : () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/login');
                        }
                      },
                child: const Text('سجّل الدخول'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
