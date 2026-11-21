import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/parcel.dart';

/// Сервіс збереження локальних даних на пристрої (SharedPreferences)
/// відповідно до вимог Лабораторної роботи №5.
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  SharedPreferences? _prefs;

  // Ключі для SharedPreferences
  static const String _keyStatusNotifications = 'status_notifications';
  static const String _keyStorageReminders = 'storage_reminders';
  static const String _keyCustomParcels = 'user_custom_parcels';
  static const String _keyArchivedParcels = 'user_archived_parcels';

  /// Ініціалізація SharedPreferences при запуску
  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('StorageService init error: $e');
    }
  }

  // ---- Налаштування користувача (Профіль) ----

  bool get statusNotifications =>
      _prefs?.getBool(_keyStatusNotifications) ?? true;

  Future<bool> setStatusNotifications(bool value) async {
    try {
      return await _prefs?.setBool(_keyStatusNotifications, value) ?? false;
    } catch (e) {
      debugPrint('Error saving status notifications: $e');
      return false;
    }
  }

  bool get storageReminders => _prefs?.getBool(_keyStorageReminders) ?? true;

  Future<bool> setStorageReminders(bool value) async {
    try {
      return await _prefs?.setBool(_keyStorageReminders, value) ?? false;
    } catch (e) {
      debugPrint('Error saving storage reminders: $e');
      return false;
    }
  }

  // ---- Збереження посилок у локальному сховищі ----

  List<Parcel>? loadCustomParcels() {
    try {
      final raw = _prefs?.getString(_keyCustomParcels);
      if (raw == null || raw.isEmpty) return null;
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => Parcel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error loading parcels from SharedPreferences: $e');
      return null;
    }
  }

  Future<void> saveCustomParcels(List<Parcel> parcels) async {
    try {
      final list = parcels.map((p) => p.toJson()).toList();
      await _prefs?.setString(_keyCustomParcels, jsonEncode(list));
    } catch (e) {
      debugPrint('Error saving parcels to SharedPreferences: $e');
    }
  }

  List<Parcel>? loadArchivedParcels() {
    try {
      final raw = _prefs?.getString(_keyArchivedParcels);
      if (raw == null || raw.isEmpty) return null;
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => Parcel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error loading archived parcels from SharedPreferences: $e');
      return null;
    }
  }

  Future<void> saveArchivedParcels(List<Parcel> parcels) async {
    try {
      final list = parcels.map((p) => p.toJson()).toList();
      await _prefs?.setString(_keyArchivedParcels, jsonEncode(list));
    } catch (e) {
      debugPrint('Error saving archived parcels to SharedPreferences: $e');
    }
  }
}
