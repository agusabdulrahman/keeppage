import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart' show closeInAppWebView;

import '../app/env.dart';

/// Google Drive scope: only files the user picks or the app creates.
const String kDriveFileScope = 'https://www.googleapis.com/auth/drive.file';

/// Deep link the mobile apps return to after Google sign-in. Must also be in
/// Supabase → Authentication → URL Configuration → Redirect URLs.
const String kMobileRedirect = 'io.supabase.pustakadrive://login-callback';

/// Signed-in user as the UI needs it.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    this.avatarUrl,
  });

  final String id;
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
      id: u.id,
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
    _sub = auth.onAuthStateChange.listen((data) {
      // iOS signs in inside the app; that browser stays open over the app
      // after returning unless it is closed here.
      if (data.event == AuthChangeEvent.signedIn &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.iOS) {
        unawaited(closeInAppWebView());
      }
      _update(data.session);
    });
  }

  StreamSubscription<AuthState>? _sub;

  AppUser? user;

  /// Short-lived Google access token for the Drive API (about 1 hour) and
  /// when it stops being usable. Renewed through the `google-token` Edge
  /// Function, which keeps the refresh token on the server.
  String? _driveToken;
  DateTime? _driveTokenExpiry;
  String? _storedRefreshToken;

  bool get isConfigured => Env.hasSupabase;
  bool get isSignedIn => user != null;

  void _update(Session? session) {
    user = session == null ? null : AppUser.fromSupabase(session.user);
    if (session == null) {
      _driveToken = null;
      _driveTokenExpiry = null;
    } else {
      final token = session.providerToken;
      if (token != null) _setDriveToken(token, const Duration(minutes: 55));
      // Right after a Google sign-in Supabase also gives the refresh token:
      // hand it to the server once so later sessions can renew Drive access.
      final refresh = session.providerRefreshToken;
      if (refresh != null && refresh != _storedRefreshToken) {
        _storedRefreshToken = refresh;
        unawaited(_storeRefreshToken(refresh));
      }
    }
    notifyListeners();
  }

  void _setDriveToken(String token, Duration lifetime) {
    _driveToken = token;
    _driveTokenExpiry = DateTime.now().add(lifetime);
  }

  Future<void> _storeRefreshToken(String refreshToken) async {
    try {
      await Supabase.instance.client.functions.invoke(
        'google-token',
        body: {
          'action': 'store',
          'refresh_token': refreshToken,
          'scope': kDriveFileScope,
        },
      );
    } on Exception catch (e) {
      // Not fatal: Drive still works until the current token expires.
      debugPrint('google-token store failed: $e');
    }
  }

  /// A valid Google access token for Drive, renewed on the server when the
  /// current one is missing or about to expire. Null means the user has to
  /// sign in with Google again (no or revoked refresh token).
  Future<String?> getDriveAccessToken() async {
    final expiry = _driveTokenExpiry;
    if (_driveToken != null &&
        expiry != null &&
        DateTime.now().isBefore(expiry.subtract(const Duration(minutes: 2)))) {
      return _driveToken;
    }
    if (!isSignedIn) return null;
    try {
      final res = await Supabase.instance.client.functions.invoke(
        'google-token',
        body: const {'action': 'access_token'},
      );
      final data = res.data;
      if (data is! Map<String, dynamic>) return null;
      final token = data['access_token'] as String?;
      final seconds = (data['expires_in'] as num?)?.toInt() ?? 3600;
      if (token == null) return null;
      _setDriveToken(token, Duration(seconds: seconds));
      return token;
    } on FunctionException catch (e) {
      debugPrint('google-token refresh failed: ${e.status}');
      return null;
    }
  }

  Future<void> signInWithGoogle() async {
    final opened = await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? Uri.base.origin : kMobileRedirect,
      scopes: kDriveFileScope,
      // offline + consent: Google also returns a refresh token for Drive.
      queryParams: const {'access_type': 'offline', 'prompt': 'consent'},
    );
    if (!opened) throw const SignInNotOpenedException();
  }

  /// Signs out and deletes the stored Google refresh token on the server.
  Future<void> signOut() async {
    try {
      await Supabase.instance.client.functions.invoke(
        'google-token',
        body: const {'action': 'revoke'},
      );
    } on Exception catch (e) {
      debugPrint('google-token revoke failed: $e');
    }
    _storedRefreshToken = null;
    await Supabase.instance.client.auth.signOut();
  }

  /// Deletes the account and everything stored for it on the server. Files in
  /// Google Drive stay. Throws if the server could not delete it.
  Future<void> deleteAccount() async {
    await Supabase.instance.client.functions.invoke(
      'google-token',
      body: const {'action': 'delete_account'},
    );
    _storedRefreshToken = null;
    await Supabase.instance.client.auth.signOut(scope: SignOutScope.local);
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }
}

class SignInNotOpenedException implements Exception {
  const SignInNotOpenedException();

  @override
  String toString() => 'Halaman login Google tidak bisa dibuka.';
}
