# Keeppage

Pembaca ebook (PDF & EPUB) yang membaca langsung dari **Google Drive milik Anda**. File buku tetap di Drive; Keeppage hanya menyimpan metadata, posisi baca, highlight, dan statistik.

**Coba sekarang:** https://keeppage.agusabdulrahman069.workers.dev/

Dibuat dengan Flutter, jadi satu kode untuk web dan mobile. Tampilannya responsif: di bawah 900px memakai layout mobile (bottom nav), di atasnya layout web (sidebar).

## Fitur

| | |
|---|---|
| **Masuk dengan Google** | Lewat Supabase Auth, hanya minta izin `drive.file` (aplikasi cuma bisa melihat file yang Anda pilih sendiri). |
| **Tambah dari Drive** | Google Drive Picker (web): pilih atau upload PDF/EPUB. |
| **Cover asli** | Gambar cover EPUB atau halaman pertama PDF, dikecilkan ke JPEG < 200 KB. Judul & penulis EPUB diambil dari metadata file. |
| **Reader PDF** | Dirender dengan PDFium (WASM di web). Posisi halaman tersimpan otomatis. |
| **Reader EPUB** | Teks per bab dengan gaya baca desain: font Lora, tema light/sepia/dark, ukuran huruf A−/A+. Posisi bab + scroll tersimpan. |
| **Highlight** | Blok teks di EPUB → pilih warna + catatan. Semua highlight di halaman **Catatan**, bisa disalin sebagai Markdown. |
| **Statistik** | Streak harian, rekor, halaman, jam baca, heatmap 9 minggu dari sesi baca asli. |
| **Rak pintar** | Sedang Dibaca, Baru Ditambahkan, Belum Disentuh, Sering Dibaca (dibuka 5+ kali). |
| **Tanpa login ulang** | Refresh token Google disimpan terenkripsi di server; token Drive diperbarui otomatis. |

Tanpa konfigurasi Supabase, aplikasi tetap jalan dengan data contoh (dipakai untuk tes dan CI).

## Arsitektur

```mermaid
flowchart LR
  App["Flutter app<br/>(web / mobile)"]
  Auth["Supabase Auth<br/>(Google OAuth)"]
  DB[("Postgres + RLS<br/>books, highlights,<br/>reading_sessions")]
  Storage[("Storage: covers<br/>(privat, per user)")]
  Fn["Edge Function<br/>google-token"]
  Drive["Google Drive API<br/>+ Picker"]

  App -- login --> Auth
  App -- data --> DB
  App -- cover JPEG --> Storage
  App -- "access token baru" --> Fn
  Fn -- "refresh token (AES-GCM)" --> DB
  Fn -- "tukar token" --> Google["Google OAuth"]
  App -- "unduh file buku" --> Drive
```

Prinsip keamanan:

- **File buku tidak pernah lewat server.** Aplikasi mengunduh langsung dari Drive dengan token milik user.
- **Semua tabel memakai RLS**: setiap user hanya bisa membaca dan mengubah barisnya sendiri.
- **Rahasia ada di server saja.** Client secret Google dan kunci enkripsi token hanya ada di secret Edge Function. Aplikasi cuma memakai nilai publik: URL Supabase, publishable key, client ID, dan API key Picker yang dibatasi domain.
- Tabel `google_tokens` tanpa policy sama sekali, hanya service role (Edge Function) yang bisa membacanya.

## Struktur proyek

```
lib/
  main.dart               Entry point (KeeppageApp)
  app/                    Shell (navigasi, layout), tema, konfigurasi Env
  data/                   Model, repository Supabase, auth, Drive, parser EPUB,
                          pembuat cover, perhitungan statistik
  pages/                  Beranda, Rak, Statistik, Catatan, Drive, reader PDF/EPUB
  widgets/                Komponen bersama (cover, grid, picker, sheet highlight)
supabase/
  migrations/             Skema database, bucket covers, tabel google_tokens
  functions/google-token/ Edge Function refresh token Google
web/                      index.html, bridge Google Picker (drive_picker.js)
tool/cf_build.sh          Build command Cloudflare
docs/design-templates/    Desain acuan (HTML mobile & web)
test/                     Unit & widget test
```

## Menjalankan di lokal

Butuh **Flutter 3.41.2** (versi yang sama dengan CI).

```bash
flutter pub get

# Data contoh, tanpa backend
flutter run -d chrome

# Dengan Supabase + Google Drive
cp config/supabase.example.json config/supabase.json   # lalu isi nilainya
flutter run -d chrome --web-port=3000 --dart-define-from-file=config/supabase.json
```

`config/supabase.json` tidak di-commit. Isinya:

| Kunci | Keterangan |
|---|---|
| `SUPABASE_URL` | `https://<project-ref>.supabase.co` |
| `SUPABASE_PUBLISHABLE_KEY` | `sb_publishable_...` (aman di client karena RLS) |
| `GOOGLE_WEB_CLIENT_ID` | OAuth client ID tipe *Web application* |
| `GOOGLE_API_KEY` | Browser key, dibatasi ke Google Picker API + domain aplikasi |

Port `3000` dipakai karena domain itu yang didaftarkan di Google Cloud dan Supabase. Di Windows cukup jalankan `.\tool\run_web.ps1`.

Pengaturan Supabase dan Google cukup sekali. *Site URL* tetap alamat produksi; `http://localhost:3000` ada di *Redirect URLs* berdampingan dengan alamat produksi.

## Setup backend (sekali saja)

### Supabase

1. Jalankan migrasi di `supabase/migrations/` (berurutan).
2. Deploy Edge Function `supabase/functions/google-token`.
3. Isi secret Edge Function:
   - `GOOGLE_CLIENT_ID`: client ID yang sama dengan aplikasi.
   - `GOOGLE_CLIENT_SECRET`: client secret OAuth (jangan pernah taruh di aplikasi).
   - `TOKEN_ENCRYPTION_KEY`: 32 byte acak dalam base64. Jangan diganti setelah dipakai; kalau berubah, semua user harus login ulang. Contoh (PowerShell):
     `[Convert]::ToBase64String([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32))`
4. **Authentication → Providers → Google**: aktifkan, isi client ID & secret.
5. **Authentication → URL Configuration**: masukkan `http://localhost:3000` dan domain produksi ke *Redirect URLs*.

### Google Cloud

1. Aktifkan **Google Drive API** dan **Google Picker API**.
2. OAuth consent screen dengan scope `.../auth/drive.file`. Selama status *Testing*, tambahkan akun penguji di *Test users*.
3. OAuth client *Web application*:
   - *Authorized JavaScript origins*: `http://localhost:3000` dan domain produksi.
   - *Authorized redirect URIs*: `https://<project-ref>.supabase.co/auth/v1/callback`.
4. API key dibatasi ke Google Picker API, dengan *Website restrictions* untuk localhost dan domain produksi.

## Deploy ke Cloudflare Workers

Setiap push ke `main` di-build dan di-deploy otomatis oleh Cloudflare Workers Builds.

| Pengaturan | Nilai |
|---|---|
| Build command | `bash tool/cf_build.sh` |
| Deploy command | `npx wrangler deploy` |
| Build variables | `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_API_KEY` |

`tool/cf_build.sh` memasang Flutter 3.41.2 lalu menjalankan `flutter build web --release`; script berhenti dengan pesan jelas kalau ada variabel yang kosong. `wrangler.jsonc` menyajikan `build/web` dengan fallback SPA, dan `web/_headers` membuat file inti aplikasi tidak di-cache supaya deploy baru langsung terpakai.

Domain produksi juga harus didaftarkan di Supabase (Redirect URLs) dan Google Cloud (JavaScript origins + batasan API key).

## Pengembangan

```bash
./verify.sh
```

Satu perintah untuk semua pemeriksaan, sama seperti CI: cek komentar suppress, `dart format`, `flutter analyze` (aturan ketat, info pun dianggap error), dan seluruh test. Pekerjaan dianggap selesai hanya kalau ini hijau.

Aturan kerja:

- `main` terlindungi: semua perubahan lewat branch + pull request, dan check `verify` harus lolos.
- Dilarang mematikan lint dengan `// ignore:` dan sejenisnya; perbaiki akar masalahnya.
- Alur fitur untuk dicoba manual ada di [`FEATURE_MAP.md`](FEATURE_MAP.md); aturan untuk agen AI di [`AGENTS.md`](AGENTS.md).

## Uji di iPhone (Codemagic + Sideloadly)

`codemagic.yaml` membuat IPA tanpa signing (workflow `ios-sideload`).

1. Di Codemagic, tambahkan `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY` ke grup variabel `keeppage`.
2. Jalankan workflow dari branch yang ingin diuji, lalu unduh `Keeppage-unsigned.ipa`.
3. Pasang ke iPhone dengan Sideloadly memakai Apple ID Anda. Dengan Apple ID gratis, aplikasi berlaku 7 hari.

## Build Android & rilis Play Store

Identitas aplikasi: nama store **KeepPage: Cloud Ebook Reader**, label launcher `KeepPage`, package `app.keeppage.reader` (tidak bisa diubah lagi setelah dibuat di Play Console). Bundle ID iOS sama: `app.keeppage.reader`.

```bash
flutter clean
D="--dart-define-from-file=config/supabase.json"
flutter build apk --release $D                  # testing: build/app/outputs/flutter-apk/app-release.apk
flutter build apk --release --split-per-abi $D  # APK per CPU; HP modern pakai app-arm64-v8a-release.apk
flutter build appbundle --release $D            # Play Store: build/app/outputs/bundle/release/app-release.aab
flutter run --release $D                        # coba langsung di HP via USB
```

Catatan:

- **Selalu sertakan `--dart-define-from-file=config/supabase.json`** (salin dari `config/supabase.example.json`). Tanpa itu URL/key Supabase kosong dan aplikasi hanya jalan dengan data contoh. File ini tidak ikut git; nilainya tertanam di APK/AAB, jadi isi hanya kunci publik.
- Tanpa keystore sendiri, build release ditandatangani debug key: cukup untuk testing APK, **ditolak Play Store**. Sebelum upload AAB, buat upload keystore, isi `android/key.properties`, dan atur `signingConfigs` di `android/app/build.gradle.kts`. Simpan keystore dengan aman; kalau hilang, update aplikasi tidak bisa dirilis.
- Login Google/Drive di Android butuh OAuth client tipe Android di Google Cloud Console dengan package `app.keeppage.reader` dan SHA-1 keystore (debug untuk testing, upload/Play App Signing untuk rilis).
- Aplikasi lama dengan package `com.example.pustakadrive` ter-install terpisah; hapus kalau tidak dipakai.
- Ikon web (favicon, PWA) ada di `web/`, sumbernya `assets/icons/`. Setelah ganti ikon, build ulang web dan bersihkan cache browser/service worker.

## Batasan saat ini

- Google Drive Picker hanya ada di web. Aplikasi Android dan iOS memakai pemilih file bawaan (Drive juga muncul di sana; di iOS lewat aplikasi Files, kalau aplikasi Google Drive terpasang); file yang dipilih disalin ke folder "Keeppage".
- PDF hasil scan (tanpa teks) tidak bisa di-highlight.
- Reader EPUB menampilkan teks saja (gambar dan tabel di dalam buku belum).
- EPUB ber-DRM tidak bisa dibuka.
