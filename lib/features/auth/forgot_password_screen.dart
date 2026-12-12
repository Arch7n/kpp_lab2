import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/analytics_service.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'auth_controller.dart';

/// Password recovery screen with Firebase Auth logic connected to the custom UI layout
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    context.read<AuthController>().resetError();
    AnalyticsService.instance.logScreen('forgot_password');
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final ok =
        await context.read<AuthController>().sendPasswordReset(_emailCtrl.text);
    if (ok && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Відновлення пароля')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.xxl,
            AppSpacing.screen,
            AppSpacing.lg,
          ),
          child: _sent ? _buildSent(textTheme, scheme) : _buildForm(auth, textTheme, scheme),
        ),
      ),
    );
  }

  Widget _buildForm(
    AuthController auth,
    TextTheme textTheme,
    ColorScheme scheme,
  ) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          const IconBadge(icon: Icons.lock_reset, circle: true),
          const SizedBox(height: AppSpacing.xl),
          Text('Забули пароль?', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Введіть email, вказаний під час реєстрації. Ми надішлемо '
            'посилання для створення нового пароля.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          ErrorBanner(auth.errorMessage),
          AppTextField(
            controller: _emailCtrl,
            enabled: !auth.isLoading,
            label: 'Email',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: Validators.email,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Надіслати лист',
            isLoading: auth.isLoading,
            onPressed: auth.isLoading ? null : _submit,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Не отримали лист? Перевірте папку «Спам» або надішліть '
            'повторно через 60 с.',
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSent(TextTheme textTheme, ColorScheme scheme) {
    return Column(
      children: [
        const IconBadge(icon: Icons.mark_email_read_outlined, circle: true),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Перевірте пошту',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Якщо акаунт із такою поштою існує, ми надіслали лист із '
          'посиланням для скидання пароля. Перевірте також папку «Спам».',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        PrimaryButton(
          label: 'Повернутися до входу',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
