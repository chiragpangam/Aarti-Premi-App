import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/home_screen.dart';
import 'services/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppStore.init();

  // Works without internet too: it only restores what is saved on the phone.
  await Supabase.initialize(
    url: supabaseProjectUrl,
    publishableKey: supabasePublishableKey,
  );

  runApp(const AartiApp());
}

class AartiApp extends StatelessWidget {
  const AartiApp({super.key});

  static ThemeData _theme(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFD35400),
        brightness: brightness,
      ),
      useMaterial3: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Aarti App',
      theme: _theme(Brightness.light),
      // Follows the phone, so reading is comfortable in the evening.
      darkTheme: _theme(Brightness.dark),
      navigatorObservers: [routeObserver],
      home: const HomeScreen(),
    );
  }
}
