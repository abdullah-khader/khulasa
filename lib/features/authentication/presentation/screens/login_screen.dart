import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../controllers/auth_controller.dart';
import '../validation/auth_validators.dart';
import '../widgets/auth_layout.dart';

class LoginScreen extends StatefulWidget {
  final AuthController authController;

  const LoginScreen({super.key, required this.authController});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  Future<void> _login() async {
    final authController = widget.authController;

    if (authController.isLoading) return;

    if (_formKey.currentState?.validate() != true) return;

    FocusScope.of(context).unfocus();

    final result = await authController.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (ModalRoute.of(context)?.isCurrent == false) return;

    if (result) {
      _passwordController.clear();

      context.go('/');
      return;
    }

    if (authController.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تسجيل الدخول. تحقق من بياناتك وحاول مرة أخرى.'),
        ),
      );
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
                        context.go('/');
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
              Text('تسجيل', style: theme.textTheme.headlineLarge),

              Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 5,
                    height: 10,
                    child: Container(color: AppColors.accent),
                  ),

                  Text('الدخول', style: theme.textTheme.headlineLarge),
                ],
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Screen description
          Text(
            'أدخل بريدك وكلمة المرور.',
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

          // Password label
          Text('كلمة المرور', style: theme.textTheme.labelLarge),

          const SizedBox(height: AppSpacing.sm),

          // Password field
          TextFormField(
            controller: _passwordController,
            enabled: !isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!isLoading) {
                _login();
              }
            },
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

              return null;
            },
          ),

          const SizedBox(height: AppSpacing.sm),

          // Remember me and forgot password
          Row(
            children: [
              Expanded(
                child: CheckboxListTile(
                  value: _rememberMe,
                  title: Text('تذكّرني', style: theme.textTheme.bodyMedium),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: isLoading
                      ? null
                      : (value) {
                          setState(() {
                            _rememberMe = value ?? false;
                          });
                        },
                ),
              ),

              TextButton(
                onPressed: isLoading
                    ? null
                    : () {
                        context.push('/forgot-password');
                      },
                child: const Text('نسيت كلمة المرور؟'),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // Login button
          FilledButton(
            onPressed: isLoading ? null : _login,
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('دخول'),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Divider
          Row(
            children: [
              Expanded(
                child: Divider(color: theme.colorScheme.outline, thickness: 1),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  'أو',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),

              Expanded(
                child: Divider(color: theme.colorScheme.outline, thickness: 1),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // Guest access button
          OutlinedButton(
            onPressed: isLoading
                ? null
                : () {
                    context.go('/');
                  },
            child: const Text('تصفّح كزائر'),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Create account link
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('ما عندك حساب؟'),

              TextButton(
                onPressed: isLoading
                    ? null
                    : () {
                        context.push('/register');
                      },
                child: const Text('أنشئ حسابًا'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
