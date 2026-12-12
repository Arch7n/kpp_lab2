import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/services/crash_reporter.dart';
import 'core/services/storage_service.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/parcels/parcels_controller.dart';
import 'features/profile/profile_controller.dart';
import 'firebase_options.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Ініціалізація Firebase (Auth, Firestore, Storage, Analytics, Crashlytics)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await Supabase.initialize(
    url: 'https://kuxktupeugqrgisrdhlw.supabase.co',
    publishableKey: 'sb_publishable_QTal_LrewDDnbHj0B27SgA__-Ssxeuu',
  );

  // 2. Обробники помилок Flutter/Dart -> Crashlytics
  await CrashReporter.init();

  // 3. Локальне сховище SharedPreferences (ЛР5)
  await StorageService.instance.init();

  // 4. Єдиний екземпляр репозиторію на весь застосунок
  final authRepository = AuthRepository();

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        ChangeNotifierProvider<AuthController>(
          create: (_) => AuthController(authRepository),
        ),
        ChangeNotifierProvider<ProfileController>(
          create: (_) => ProfileController(authRepository),
        ),
        ChangeNotifierProxyProvider<AuthRepository, ParcelsController>(
          create: (ctx) => ParcelsController(
            initialUserId: ctx.read<AuthRepository>().currentUser?.uid,
          ),
          update: (_, authRepo, parcelsCtrl) {
            final uid = authRepo.currentUser?.uid;
            parcelsCtrl?.updateUserId(uid);
            return parcelsCtrl ?? ParcelsController(initialUserId: uid);
          },
        ),
      ],
      child: const ParcelTrackApp(),
    ),
  );
}
