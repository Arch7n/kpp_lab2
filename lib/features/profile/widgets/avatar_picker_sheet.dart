import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../profile_controller.dart';

/// Готові аватари з визначеними HTTPS-посиланнями (PNG)
const List<String> kAvatarPresets = [
  'https://api.dicebear.com/9.x/adventurer/png?seed=Felix&size=256',
  'https://api.dicebear.com/9.x/adventurer/png?seed=Aneka&size=256',
  'https://api.dicebear.com/9.x/adventurer/png?seed=Milo&size=256',
  'https://api.dicebear.com/9.x/adventurer/png?seed=Luna&size=256',
  'https://api.dicebear.com/9.x/bottts/png?seed=Robo&size=256',
  'https://api.dicebear.com/9.x/bottts/png?seed=Pixel&size=256',
];

/// Bottom sheet вибору та завантаження фото профілю (Firebase Cloud Storage)
/// Повертає обране/завантажене HTTPS-посилання або null
class AvatarPickerSheet extends StatefulWidget {
  const AvatarPickerSheet({super.key, this.currentUrl});

  final String? currentUrl;

  @override
  State<AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<AvatarPickerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _urlCtrl = TextEditingController();

  String? _preset;
  String? _customUrl;
  bool _isUploading = false;

  String? get _chosen => _customUrl ?? _preset;

  @override
  void initState() {
    super.initState();
    if (kAvatarPresets.contains(widget.currentUrl)) {
      _preset = widget.currentUrl;
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (xFile == null) return;
    if (!mounted) return;

    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;
    final ctrl = context.read<ProfileController>();

    setState(() => _isUploading = true);

    try {
      final uploadedUrl = await ctrl.uploadAvatar(
        userId: user.uid,
        file: File(xFile.path),
      );

      if (!mounted) return;
      if (uploadedUrl != null) {
        Navigator.of(context).pop(uploadedUrl);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Помилка завантаження фото у Cloud Storage: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _onUrlChanged(String value) {
    final text = value.trim();
    setState(() {
      _customUrl = (text.isNotEmpty && Validators.httpsUrl(text) == null)
          ? text
          : null;
    });
  }

  void _selectPreset(String url) {
    setState(() {
      _preset = url;
      _customUrl = null;
      _urlCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Фото профілю', style: theme.textTheme.titleLarge),
              if (_isUploading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Завантаження власного файлу (FR-04, Лабораторна №6)
          Text(
            'Завантажити власне фото (Cloud Storage):',
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isUploading ? null : () => _pickAndUpload(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Камера'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isUploading ? null : () => _pickAndUpload(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Галерея'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Або готові аватари
          Text(
            'Або оберіть готовий аватар:',
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < kAvatarPresets.length; i++)
                Semantics(
                  button: true,
                  selected: _preset == kAvatarPresets[i] && _customUrl == null,
                  label: 'Аватар ${i + 1}',
                  child: GestureDetector(
                    onTap: () => _selectPreset(kAvatarPresets[i]),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 3,
                          color: (_preset == kAvatarPresets[i] && _customUrl == null)
                              ? theme.colorScheme.primary
                              : Colors.transparent,
                        ),
                      ),
                      child: UserAvatar(
                        initials: '',
                        photoUrl: kAvatarPresets[i],
                        radius: 26,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Введення власного URL
          Form(
            key: _formKey,
            child: AppTextField(
              controller: _urlCtrl,
              label: 'Або введіть власне HTTPS-посилання',
              helperText: 'https://example.com/avatar.png',
              keyboardType: TextInputType.url,
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return null;
                return Validators.httpsUrl(t);
              },
              onChanged: _onUrlChanged,
            ),
          ),
          if (_customUrl != null) ...[
            const SizedBox(height: 12),
            Center(
              child: Column(
                children: [
                  Text('Попередній перегляд:', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 6),
                  UserAvatar(initials: '', photoUrl: _customUrl, radius: 32),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Зберегти',
            onPressed: (_chosen != null && !_isUploading)
                ? () {
                    if (_urlCtrl.text.trim().isNotEmpty &&
                        !_formKey.currentState!.validate()) {
                      return;
                    }
                    Navigator.of(context).pop(_chosen);
                  }
                : null,
          ),
        ],
      ),
    );
  }
}
