import 'package:flutter/material.dart';

import 'core/services/analytics_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_gate.dart';

class ParcelTrackApp extends StatelessWidget {
  const ParcelTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ParcelTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      navigatorObservers: [
        AnalyticsService.instance.observer,
      ],
      home: const AuthGate(),
    );
  }
}
