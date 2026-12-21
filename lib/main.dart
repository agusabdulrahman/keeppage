import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/entry_gate.dart';
import 'app/env.dart';
import 'app/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Env.hasSupabase) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
    );
  }
  runApp(const PustakaDriveApp());
}

class PustakaDriveApp extends StatelessWidget {
  const PustakaDriveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PustakaDrive',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const EntryGate(),
    );
  }
}
