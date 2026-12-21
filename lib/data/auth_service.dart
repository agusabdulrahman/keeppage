import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/env.dart';

/// Google Drive scope: only files the user picks or the app creates.
const String kDriveFileScope = 'https://www.googleapis.com/auth/drive.file';

/// Deep link the mobile apps return to after Google sign-in. Must also be in
/// Supabase → Authentication → URL Configuration → Redirect URLs.
const String kMobileRedirect = 'io.supabase.pustakadrive://login-callback';

/// Signed-in user as the UI needs it.
class AppUser {
  const AppUser({required this.email, required this.name, this.avatarUrl});

  final String email;
  final String name;
  final String? avatarUrl;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    final letters = parts.where((p) => p.isNotEmpty).take(2).map((p) => p[0]);
    final s = letters.join().toUpperCase();
    return s.isEmpty ? '?' : s;
  }

  static AppUser fromSupabase(User u) {
    final meta = u.userMetadata ?? const <String, dynamic>{};
    final email = u.email ?? '';
    return AppUser(
      email: email,
      name:
          (meta['full_name'] as String?) ?? (meta['name'] as String?) ?? email,
      avatarUrl: meta['avatar_url'] as String?,
    );
  }
}

/// Google sign-in through Supabase Auth, asking for `drive.file` access.
class AuthService extends ChangeNotifier {
  AuthService() {
    if (!Env.hasSupabase) return;
    final auth = Supabase.instance.client.auth;
    _update(auth.currentSession);
    _sub = auth.onAuthStateChange.listen((data) => _update(data.session));
  }

  StreamSubscription<AuthState>? _sub;

  AppUser? user;

  /// Google access token for the Drive API. Supabase only hands it over right
  /// after sign-in and does not refresh it, so it is kept in memory and may be
  /// null after a reload (then the user signs in again to reach Drive).
  String? driveAccessToken;

  bool get isConfigured => Env.hasSupabase;
  bool get isSignedIn => user != null;

  void _update(Session? session) {
    user = session == null ? null : AppUser.fromSupabase(session.user);
    final token = session?.providerToken;
    if (session == null) {
      driveAccessToken = null;
    } else if (token != null) {
      driveAccessToken = token;
    }
    notifyListeners();
  }

  Future<void> signInWithGoogle() async {
    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? Uri.base.origin : kMobileRedirect,
      scopes: kDriveFileScope,
      // offline + consent: Google also returns a refresh token for Drive.
      queryParams: const {'access_type': 'offline', 'prompt': 'consent'},
    );
  }

  Future<void> signOut() => Supabase.instance.client.auth.signOut();

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
