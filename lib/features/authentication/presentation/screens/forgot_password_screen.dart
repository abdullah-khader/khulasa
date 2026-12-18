import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../controllers/auth_controller.dart';
import '../validation/auth_validators.dart';
import '../widgets/auth_layout.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final AuthController authController;

  const ForgotPasswordScreen({super.key, required this.authController});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _tokenController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _codeRequested = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  String? _recoveryEmail;

  Future<void> _requestCode() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();

    final result = await widget.authController.requestPasswordReset(
      email: email,
    );

    if (!mounted) return;

    if (result) {
      setState(() {
        _recoveryEmail = email;
        _codeRequested = true;
      });
    } else {
      _showMessage('تعذر طلب رمز التحقق. حاول مرة أخرى.');
    }
  }

  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final result = await widget.authController.resetPassword(
      email: _recoveryEmail!,
      token: _tokenController.text.trim(),
      newPassword: _passwordController.text,
    );

    if (!mounted) return;

    _passwordController.clear();
    _confirmPasswordController.clear();

    if (result) {
      _tokenController.clear();

      _showMessage('تم تغيير كلمة المرور بنجاح.');

      context.go('/login');
    } else {
      _showMessage(
        'تعذر تغيير كلمة المرور. تحقق من الرمز أو اطلب رمزًا جديدًا.',
      );
    }
  }

  void _requestNewCode() {
    _tokenController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();

    setState(() {
      _codeRequested = false;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, child) {
        final isLoading = widget.authController.isLoading;

        return PopScope(
          canPop: !isLoading,
          child: AuthLayout(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Back button
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconButton(
                      onPressed: isLoading ? null : _goBack,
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

                  // Title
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
                          Text(
                            'كلمة المرور',
                            style: theme.textTheme.headlineLarge,
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  Text(
                    _codeRequested
                        ? 'إذا كان بريدك مسجلًا، سيصلك رمز التحقق.'
                        : 'أدخل بريدك الإلكتروني لاستعادة كلمة المرور.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xxl),

                  // Request recovery code
                  if (!_codeRequested) ...[
                    Text(
                      'البريد الإلكتروني',
                      style: theme.textTheme.labelLarge,
                    ),

                    const SizedBox(height: AppSpacing.sm),

                    TextFormField(
                      controller: _emailController,
                      enabled: !isLoading,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        hintText: 'student@gmail.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: AuthValidators.email,
                    ),
                  ],

                  // Verify code and reset password
                  if (_codeRequested) ...[
                    Text('رمز التحقق', style: theme.textTheme.labelLarge),

                    const SizedBox(height: AppSpacing.sm),

                    TextFormField(
                      controller: _tokenController,
                      enabled: !isLoading,
                      keyboardType: TextInputType.number,
                      textDirection: TextDirection.ltr,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(8),
                      ],
                      decoration: const InputDecoration(
                        hintText: '00000000',
                        prefixIcon: Icon(Icons.pin_outlined),
                      ),
                      validator: (value) {
                        if (value == null ||
                            !RegExp(r'^[0-9]{8}$').hasMatch(value)) {
                          return 'أدخل رمز التحقق المكون من 8 أرقام';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    Text(
                      'كلمة المرور الجديدة',
                      style: theme.textTheme.labelLarge,
                    ),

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

                    Text(
                      'تأكيد كلمة المرور',
                      style: theme.textTheme.labelLarge,
                    ),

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
                                    _obscureConfirmPassword =
                                        !_obscureConfirmPassword;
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
                  ],

                  const SizedBox(height: AppSpacing.xxl),

                  // Submit button
                  FilledButton(
                    onPressed: isLoading
                        ? null
                        : _codeRequested
                        ? _resetPassword
                        : _requestCode,
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _codeRequested
                                ? 'تغيير كلمة المرور'
                                : 'إرسال رمز التحقق',
                          ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  if (_codeRequested)
                    TextButton(
                      onPressed: isLoading ? null : _requestNewCode,
                      child: const Text('طلب رمز جديد أو تعديل البريد'),
                    ),

                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            context.go('/login');
                          },
                    child: const Text('العودة لتسجيل الدخول'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
