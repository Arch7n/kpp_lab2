import 'dart:ui';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Обгортка над Firebase Crashlytics.
/// ВАЖЛИВО: у reason/log не передаємо паролі, токени та email.
class CrashReporter {
  CrashReporter._();

  static FirebaseCrashlytics get _c => FirebaseCrashlytics.instance;

  /// Викликати в main() після Firebase.initializeApp().
  static Future<void> init() async {
    // Для лабораторної залишаємо збір увімкненим і в debug.
    // У реальному проєкті зазвичай: setCrashlyticsCollectionEnabled(!kDebugMode)
    await _c.setCrashlyticsCollectionEnabled(true);

    // Помилки, перехоплені фреймворком Flutter (віджети, рендер).
    FlutterError.onError = _c.recordFlutterFatalError;

    // Необроблені помилки поза Flutter-фреймворком (async-код, ізолят).
    PlatformDispatcher.instance.onError = (error, stack) {
      _c.recordError(error, stack, fatal: true);
      return true;
    };
  }

  /// Помилка, яку застосунок обробив і продовжив працювати (non-fatal).
  static Future<void> recordNonFatal(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    try {
      await _c.recordError(error, stack, reason: reason, fatal: false);
    } catch (e) {
      debugPrint('Crashlytics recordNonFatal failed: $e');
    }
  }

  static Future<void> setUser(String? uid) async {
    try {
      await _c.setUserIdentifier(uid ?? '');
    } catch (e) {
      debugPrint('Crashlytics setUser failed: $e');
    }
  }

  /// Тестова помилка для перевірки Crashlytics
  /// Після виклику перезапустіть застосунок — non-fatal звіти зазвичай
  /// відправляються при наступному запуску.
  static Future<void> sendTestError({
    String message = 'Test error (ParcelTrack)',
    String reason = 'Manual test from profile',
  }) async {
    await _c.log('Crashlytics test: $message');
    await _c.recordError(
      Exception(message),
      StackTrace.current,
      reason: reason,
      fatal: false,
    );
  }

  /// Справжній аварійний збій (застосунок аварійно закриється і з'явиться в розділі Crashes/Fatal).
  static void forceCrash() => _c.crash();
}
