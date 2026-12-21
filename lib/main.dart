import 'package:flutter/material.dart';

import 'app/app_shell.dart';
import 'app/theme.dart';

void main() {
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
      home: const AppShell(),
    );
  }
}
