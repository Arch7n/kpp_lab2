import 'dart:io';
import '../../core/services/cloud_storage_service.dart';
import '../../core/utils/async_controller.dart';
import '../auth/data/auth_repository.dart';

/// State and actions for profile screens: name, avatar, password, phone, notification settings.
class ProfileController extends AsyncController {
  ProfileController(this._repo, {CloudStorageService? storage})
      : _storage = storage ?? CloudStorageService();

  final AuthRepository _repo;
  final CloudStorageService _storage;

  /// true if last operation failed with requires-recent-login
  bool get requiresRecentLogin => lastFailure?.requiresRecentLogin ?? false;

  Future<bool> updateDisplayName(String name) =>
      run(() => _repo.updateDisplayName(name.trim()),
          reason: 'updateDisplayName');

  Future<bool> updatePhotoUrl(String url) =>
      run(() => _repo.updatePhotoUrl(url.trim()), reason: 'updatePhotoUrl');

  /// Uploads custom avatar image from device camera/gallery to Firebase Cloud Storage
  Future<String?> uploadAvatar({
    required String userId,
    required File file,
  }) async {
    String? resultUrl;
    await run(() async {
      final url = await _storage.uploadAvatar(userId: userId, file: file);
      await _repo.updatePhotoUrl(url);
      resultUrl = url;
    }, reason: 'uploadAvatar');
    return resultUrl;
  }

  Future<bool> updatePhone(String phone) =>
      run(() => _repo.updatePhone(phone.trim()), reason: 'updatePhone');

  Future<bool> updateNotificationSettings({
    bool? statusNotifications,
    bool? storageReminders,
  }) =>
      run(
        () => _repo.updateNotificationSettings(
          statusNotifications: statusNotifications,
          storageReminders: storageReminders,
        ),
        reason: 'updateNotificationSettings',
      );

  Future<bool> changePassword(String newPassword) =>
      run(() => _repo.changePassword(newPassword), reason: 'changePassword');

  Future<bool> reauthenticate(String password) =>
      run(() => _repo.reauthenticate(password), reason: 'reauthenticate');

  Future<bool> linkGoogle() => run(_repo.linkGoogle, reason: 'linkGoogle');
}
