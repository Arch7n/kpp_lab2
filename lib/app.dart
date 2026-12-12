import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show appFlavor;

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
      // Наочна відмінність між flavor-збірками (dev / prod).
      // Якщо збірка без flavor — банер не показується.
      builder: (context, child) {
        final flavor = appFlavor;
        if (flavor == null) return child ?? const SizedBox.shrink();
        return Banner(
          message: flavor.toUpperCase(),
          location: BannerLocation.topEnd,
          color: flavor == 'dev' ? Colors.orange : Colors.green,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AuthGate(),
    );
  }
}
