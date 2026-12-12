import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/errors/auth_failure.dart';
import '../../../core/models/app_user.dart';

/// Repository for Firebase Authentication and user profile synchronization in Cloud Firestore
class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _firestore.collection('users');

  /// Stream of authentication state synced with Firestore user document
  late final Stream<AppUser?> authStateChanges =
      _auth.authStateChanges().asyncMap(_enrichWithFirestore);

  /// Current user
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<AppUser?> _enrichWithFirestore(User? user) async {
    if (user == null) return null;
    final base = _toAppUser(user);
    if (base == null) return null;

    try {
      final doc = await _usersCol.doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        return base.copyWith(
          phone: data['phone'] as String?,
          language: data['language'] as String? ?? 'Українська',
          statusNotifications: data['statusNotifications'] as bool? ?? true,
          storageReminders: data['storageReminders'] as bool? ?? true,
        );
      } else {
        // Save initial user document in Firestore
        await _usersCol.doc(user.uid).set(base.toFirestore(), SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Firestore user sync warning: $e');
    }
    return base;
  }

  // --------------------------------------------------------------------
  // Реєстрація / вхід / вихід
  // --------------------------------------------------------------------

  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final name = displayName?.trim();
        if (name != null && name.isNotEmpty) {
          await cred.user?.updateDisplayName(name);
          await cred.user?.reload();
        }
        if (cred.user != null) {
          final appUser = _toAppUser(cred.user!);
          if (appUser != null) {
            await _usersCol.doc(cred.user!.uid).set(
                  appUser.toFirestore(),
                  SetOptions(merge: true),
                );
          }
        }
      });

  Future<void> signIn({required String email, required String password}) =>
      _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        if (cred.user != null) {
          final appUser = _toAppUser(cred.user!);
          if (appUser != null) {
            await _usersCol.doc(cred.user!.uid).set(
                  appUser.toFirestore(),
                  SetOptions(merge: true),
                );
          }
        }
      });

  /// Вхід через Google
  Future<bool> signInWithGoogle() => _guard(() async {
        final provider = GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        final cred = await _auth.signInWithProvider(provider);
        if (cred.user != null) {
          final appUser = _toAppUser(cred.user!);
          if (appUser != null) {
            await _usersCol.doc(cred.user!.uid).set(
                  appUser.toFirestore(),
                  SetOptions(merge: true),
                );
          }
        }
        return cred.additionalUserInfo?.isNewUser ?? false;
      });

  /// Прив'язка Google до існуючого акаунта
  Future<void> linkGoogle() => _guard(() async {
        final provider = GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        await _requireUser().linkWithProvider(provider);
        await _requireUser().reload();
      });

  Future<void> signOut() => _guard(() => _auth.signOut());

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  // --------------------------------------------------------------------
  // Профіль
  // --------------------------------------------------------------------

  Future<void> updateDisplayName(String name) => _guard(() async {
        final user = _requireUser();
        await user.updateDisplayName(name);
        await user.reload();
        await _usersCol.doc(user.uid).set({
          'displayName': name,
          'updatedAt': DateTime.now().toIso8601String(),
        }, SetOptions(merge: true));
      });

  Future<void> updatePhotoUrl(String url) => _guard(() async {
        final user = _requireUser();
        await user.updatePhotoURL(url);
        await user.reload();
        await _usersCol.doc(user.uid).set({
          'photoUrl': url,
          'updatedAt': DateTime.now().toIso8601String(),
        }, SetOptions(merge: true));
      });

  Future<void> updatePhone(String phone) => _guard(() async {
        final user = _requireUser();
        await _usersCol.doc(user.uid).set({
          'phone': phone,
          'updatedAt': DateTime.now().toIso8601String(),
        }, SetOptions(merge: true));
      });

  Future<void> updateNotificationSettings({
    bool? statusNotifications,
    bool? storageReminders,
  }) =>
      _guard(() async {
        final user = _requireUser();
        final map = <String, dynamic>{
          'updatedAt': DateTime.now().toIso8601String(),
        };
        if (statusNotifications != null) {
          map['statusNotifications'] = statusNotifications;
        }
        if (storageReminders != null) {
          map['storageReminders'] = storageReminders;
        }
        await _usersCol.doc(user.uid).set(map, SetOptions(merge: true));
      });

  Future<void> changePassword(String newPassword) =>
      _guard(() => _requireUser().updatePassword(newPassword));

  Future<void> reauthenticate(String password) => _guard(
        () async {
          final user = _requireUser();
          final email = user.email;
          if (email == null) {
            throw const AuthFailure(
              'no-email',
              'У цього акаунта немає email для підтвердження',
            );
          }
          await user.reauthenticateWithCredential(
            EmailAuthProvider.credential(email: email, password: password),
          );
        },
        credentialMessage: 'Невірний пароль',
      );

  // --------------------------------------------------------------------
  // Допоміжні методи
  // --------------------------------------------------------------------

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        'not-authenticated',
        'Користувач не авторизований',
      );
    }
    return user;
  }

  AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    final providers = user.providerData.map((p) => p.providerId).toSet();
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      phone: user.phoneNumber,
      hasPassword: providers.contains('password'),
      hasGoogle: providers.contains('google.com'),
    );
  }

  Future<T> _guard<T>(
    Future<T> Function() action, {
    String? credentialMessage,
  }) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e, credentialMessage: credentialMessage);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure('unknown', 'Несподівана помилка: $e');
    }
  }
}
