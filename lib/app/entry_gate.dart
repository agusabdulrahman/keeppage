import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/auth_service.dart';
import '../pages/login_page.dart';
import '../pages/onboarding_page.dart';
import 'app_shell.dart';
import 'env.dart';

const String kOnboardedKey = 'onboarded';

/// Onboarding → login → app. Without Supabase configured (tests, sample-data
/// runs) or when already signed in, it goes straight to the app.
class EntryGate extends StatefulWidget {
  const EntryGate({super.key});

  @override
  State<EntryGate> createState() => _EntryGateState();
}

class _EntryGateState extends State<EntryGate> {
  AuthService? _auth;
  bool? _onboarded;
  bool _explore = false;

  @override
  void initState() {
    super.initState();
    if (!Env.hasSupabase) return;
    _auth = AuthService()..addListener(_refresh);
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _onboarded = p.getBool(kOnboardedKey) ?? false);
    });
  }

  void _refresh() => setState(() {});

  Future<void> _finishOnboarding() async {
    setState(() => _onboarded = true);
    final p = await SharedPreferences.getInstance();
    await p.setBool(kOnboardedKey, true);
  }

  @override
  void dispose() {
    _auth
      ?..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = _auth;
    if (auth == null || auth.isSignedIn || _explore) {
      return AppShell(auth: auth);
    }
    final onboarded = _onboarded;
    if (onboarded == null) return const Scaffold(backgroundColor: Colors.white);
    if (!onboarded) return OnboardingPage(onDone: _finishOnboarding);
    return LoginPage(
      onGoogle: auth.signInWithGoogle,
      onExplore: () => setState(() => _explore = true),
    );
  }
}
