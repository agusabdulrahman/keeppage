import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/entry_gate.dart';
import 'app/env.dart';
import 'app/theme.dart';
import 'pages/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Env.hasSupabase) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
    );
  }
  runApp(const KeeppageApp());
}

class KeeppageApp extends StatelessWidget {
  const KeeppageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Keeppage',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const SplashGate(child: EntryGate()),
    );
  }
}
