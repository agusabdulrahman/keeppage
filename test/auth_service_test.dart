import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

User _user(Map<String, dynamic> meta, {String? email = 'agus@example.com'}) =>
    User(
      id: 'u1',
      appMetadata: const {},
      userMetadata: meta,
      aud: 'authenticated',
      email: email,
      createdAt: '2026-12-21T00:00:00Z',
    );

void main() {
  test('reads name, email and initials from Google metadata', () {
    final u = AppUser.fromSupabase(
      _user({
        'full_name': 'Agus Abdul Rahman',
        'avatar_url': 'https://x/a.png',
      }),
    );
    expect(u.name, 'Agus Abdul Rahman');
    expect(u.email, 'agus@example.com');
    expect(u.initials, 'AA');
    expect(u.avatarUrl, 'https://x/a.png');
  });

  test('falls back to the email when there is no name', () {
    final u = AppUser.fromSupabase(_user(const {}));
    expect(u.name, 'agus@example.com');
    expect(u.initials, 'A');
  });

  test('requests only the drive.file scope', () {
    expect(kDriveFileScope, 'https://www.googleapis.com/auth/drive.file');
  });
}
