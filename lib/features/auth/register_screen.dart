import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/analytics_service.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'auth_controller.dart';

/// Registration screen with Firebase Auth logic connected to the custom UI layout
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<AuthController>().resetError();
    AnalyticsService.instance.logScreen('register');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final ok = await context.read<AuthController>().signUp(
          displayName: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );

    // After sign up, Firebase signs in the user and AuthGate updates the root to MainShell.
    // We pop this route so it doesn't stay on top of the stack.
    if (ok && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final loading = auth.isLoading;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final mutedSmall = textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm,
                  AppSpacing.screen,
                  AppSpacing.lg,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Створіть акаунт', style: textTheme.headlineSmall),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Відстежуйте посилки всіх перевізників в одному застосунку',
                        style: mutedSmall,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      ErrorBanner(auth.errorMessage),
                      AppTextField(
                        controller: _nameCtrl,
                        enabled: !loading,
                        label: "Ім'я",
                        keyboardType: TextInputType.name,
                        textCapitalization: TextCapitalization.words,
                        validator: Validators.displayName,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _emailCtrl,
                        enabled: !loading,
                        label: 'Email',
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.email,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _passwordCtrl,
                        enabled: !loading,
                        label: 'Пароль',
                        isPassword: true,
                        helperText:
                            'Мінімум 8 символів, щонайменше одна літера і одна цифра',
                        validator: Validators.password,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _confirmCtrl,
                        enabled: !loading,
                        label: 'Підтвердження пароля',
                        isPassword: true,
                        showVisibilityToggle: false,
                        textInputAction: TextInputAction.done,
                        validator: (v) =>
                            Validators.confirmPassword(v, _passwordCtrl.text),
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      PrimaryButton(
                        label: 'Зареєструватися',
                        isLoading: loading,
                        onPressed: loading ? null : _submit,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: Text(
                          'Реєструючись, ви погоджуєтеся з умовами використання',
                          textAlign: TextAlign.center,
                          style: mutedSmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            InlineLink(
              text: 'Вже є акаунт?',
              linkText: 'Увійти',
              onTap: () {
                if (!loading) Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}
