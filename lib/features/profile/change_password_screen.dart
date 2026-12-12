import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'profile_controller.dart';
import 'widgets/reauth_dialog.dart';

/// Change password screen connected to ProfileController and Firebase Auth
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _passwordsMatch = false;

  @override
  void initState() {
    super.initState();
    context.read<ProfileController>().resetError();
    AnalyticsService.instance.logScreen('change_password');
    _newPasswordController.addListener(_updateMatch);
    _confirmController.addListener(_updateMatch);
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _updateMatch() {
    final match = _confirmController.text.isNotEmpty &&
        _confirmController.text == _newPasswordController.text;
    if (match != _passwordsMatch) {
      setState(() => _passwordsMatch = match);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final profile = context.read<ProfileController>();

    // 1. Підтверджуємо поточний пароль (reauthenticate)
    if (_currentPasswordController.text.isNotEmpty) {
      final reauthed =
          await profile.reauthenticate(_currentPasswordController.text);
      if (!reauthed) return;
    }

    // 2. Змінюємо пароль у Firebase
    var ok = await profile.changePassword(_newPasswordController.text);

    // 3. Якщо сеанс застарів і потрібен повторний вхід
    if (!ok && profile.requiresRecentLogin) {
      if (!mounted) return;
      final reauthed = await ReauthDialog.show(context);
      if (reauthed) {
        ok = await profile.changePassword(_newPasswordController.text);
      }
    }

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Пароль успішно змінено')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();
    final loading = profile.isLoading;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Зміна пароля')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Для безпеки спершу введіть поточний пароль',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ErrorBanner(profile.errorMessage),
                      AppTextField(
                        controller: _currentPasswordController,
                        enabled: !loading,
                        label: 'Поточний пароль',
                        isPassword: true,
                        validator: Validators.requiredPassword,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _newPasswordController,
                        enabled: !loading,
                        label: 'Новий пароль',
                        isPassword: true,
                        helperText: 'Мінімум 8 символів, літери та цифри',
                        validator: Validators.password,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _confirmController,
                        enabled: !loading,
                        label: 'Підтвердження пароля',
                        isPassword: true,
                        showVisibilityToggle: false,
                        textInputAction: TextInputAction.done,
                        validator: (v) => Validators.confirmPassword(
                          v,
                          _newPasswordController.text,
                        ),
                        onFieldSubmitted: (_) => _save(),
                        suffixIcon: _passwordsMatch
                            ? const Icon(
                                Icons.check_circle_outline,
                                color: AppColors.success,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: PrimaryButton(
                label: 'Зберегти',
                isLoading: loading,
                onPressed: loading ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
