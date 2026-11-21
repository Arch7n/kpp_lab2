import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/app_user.dart';
import '../../core/services/crash_reporter.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../auth/auth_config.dart';
import '../auth/auth_controller.dart';
import '../auth/data/auth_repository.dart';
import 'change_password_screen.dart';
import 'profile_controller.dart';
import 'widgets/avatar_picker_sheet.dart';
import 'widgets/edit_name_dialog.dart';

/// User profile connected to Firebase Auth and ProfileController
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _statusNotifications = true;
  bool _storageReminders = true;

  @override
  void initState() {
    super.initState();
    context.read<ProfileController>().resetError();
    _statusNotifications = StorageService.instance.statusNotifications;
    _storageReminders = StorageService.instance.storageReminders;
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _editName(AppUser user) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => EditNameDialog(initialName: user.displayName ?? ''),
    );
    if (newName == null || !mounted) return;

    final profile = context.read<ProfileController>();
    final ok = await profile.updateDisplayName(newName);
    if (!mounted) return;
    _snack(ok
        ? 'Ім’я оновлено'
        : profile.errorMessage ?? 'Не вдалося оновити ім’я');
  }

  Future<void> _pickAvatar(AppUser user) async {
    final url = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AvatarPickerSheet(currentUrl: user.photoUrl),
    );
    if (url == null || !mounted) return;

    final profile = context.read<ProfileController>();
    final ok = await profile.updatePhotoUrl(url);
    if (!mounted) return;
    _snack(ok
        ? 'Фото профілю оновлено'
        : profile.errorMessage ?? 'Не вдалося оновити фото');
  }

  Future<void> _linkGoogle() async {
    final profile = context.read<ProfileController>();
    final ok = await profile.linkGoogle();
    if (!mounted) return;
    if (ok) {
      _snack('Google привʼязано до акаунта');
    } else if (profile.errorMessage != null) {
      _snack(profile.errorMessage!);
    }
  }

  Future<void> _showCrashlyticsSheet() async {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Тестування Crashlytics',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Оберіть тип події для відправки в Firebase Console:',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                title: const Text('Тестова помилка (Non-fatal)'),
                subtitle: const Text(
                  'Без закриття програми. У консолі фільтр "Event type: Non-fatal"',
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await CrashReporter.sendTestError();
                  _snack(
                    'Тестову помилку зафіксовано. Перезапустіть застосунок для відправки',
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.error_outline, color: Colors.red),
                title: const Text('Аварійний збій (Fatal Crash)'),
                subtitle: const Text(
                  'Застосунок закриється. Зʼявиться у консолі у вкладці Crashes (Fatal)',
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  CrashReporter.forceCrash();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openChangePassword() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ChangePasswordScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();
    final auth = context.watch<AuthController>();
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return const SizedBox.shrink();

    final busy = profile.isLoading || auth.isLoading;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Профіль'),
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: 'Налаштування',
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          if (busy) const LinearProgressIndicator(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              children: [
                Center(
                  child: UserAvatar(
                    initials: user.initial,
                    photoUrl: user.photoUrl,
                    radius: 40,
                    onEditPhoto: busy ? null : () => _pickAvatar(user),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  user.titleName,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge,
                ),
                if (user.email != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    user.email!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SectionHeader(title: 'Особисті дані', accent: true),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: !busy,
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Змінити ім’я'),
                  subtitle: Text(user.displayName?.isNotEmpty == true
                      ? user.displayName!
                      : 'Не вказано'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: busy ? null : () => _editName(user),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: !busy,
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Змінити фото'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: busy ? null : () => _pickAvatar(user),
                ),
                const _InfoRow(
                  icon: Icons.phone_outlined,
                  title: 'Телефон',
                  value: MockData.userPhone,
                ),
                const _InfoRow(
                  icon: Icons.language,
                  title: 'Мова',
                  value: 'Українська',
                ),
                const SectionHeader(title: 'Сповіщення', accent: true),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Зміна статусу посилки'),
                  value: _statusNotifications,
                  onChanged: (value) {
                    setState(() => _statusNotifications = value);
                    StorageService.instance.setStatusNotifications(value);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.schedule),
                  title: const Text('Нагадування про зберігання'),
                  value: _storageReminders,
                  onChanged: (value) {
                    setState(() => _storageReminders = value);
                    StorageService.instance.setStorageReminders(value);
                  },
                ),
                const SectionHeader(title: 'Безпека', accent: true),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: !busy && user.hasPassword,
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Змінити пароль'),
                  subtitle: user.hasPassword
                      ? null
                      : const Text('Недоступно для входу без пароля'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: (busy || !user.hasPassword) ? null : _openChangePassword,
                ),
                if (kGoogleAuthEnabled && !user.hasGoogle)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    enabled: !busy,
                    leading: const Icon(Icons.g_mobiledata, size: 28),
                    title: const Text('Привʼязати Google'),
                    subtitle: const Text('Вхід в один акаунт кількома способами'),
                    onTap: busy ? null : _linkGoogle,
                  ),
                if (kDebugMode) ...[
                  const SectionHeader(title: 'Налагодження', accent: true),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.bug_report_outlined),
                    title: const Text('Тестова помилка Crashlytics'),
                    subtitle: const Text('Генерація збою для тестування'),
                    onTap: _showCrashlyticsSheet,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: !busy,
                  leading: Icon(Icons.logout, color: scheme.error),
                  title: Text('Вийти', style: TextStyle(color: scheme.error)),
                  onTap: busy
                      ? null
                      : () => context.read<AuthController>().signOut(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Read-only row "icon - title - value" (phone, language)
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      trailing: Text(
        value,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
