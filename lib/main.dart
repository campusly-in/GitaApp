import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'services/ad_service.dart';
import 'services/app_prefs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await AppPrefs.instance.load();
  // Non-blocking: consent + SDK init run in the background; the UI never waits for ads.
  unawaited(AdService.instance.init());
  runApp(const GitaApp());
}

class GitaApp extends StatelessWidget {
  const GitaApp({super.key});

  static const saffron = Color(0xFFE65100);
  static const maroon = Color(0xFF5D1F0B);
  static const cream = Color(0xFFFFF8EC);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppPrefs.instance,
      builder: (context, _) => MaterialApp(
        title: 'Bhagwat Gita',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: saffron, surface: cream),
          scaffoldBackgroundColor: cream,
          appBarTheme: const AppBarTheme(
            backgroundColor: cream,
            foregroundColor: maroon,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
          ),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
