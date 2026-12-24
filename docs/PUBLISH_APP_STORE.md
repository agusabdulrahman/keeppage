# Publish Keeppage ke App Store

Status per 24 Desember 2026: IPA hasil Codemagic sudah jalan di iPhone lewat Sideloadly. Aplikasi **belum siap dikirim** ke review (lihat bagian 2).

Identitas: bundle ID `app.keeppage.reader`, iOS minimum 15.0, iPhone dan iPad.

Aturan Apple bisa berubah. Sebelum mengirim, cek lagi [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/).

## 1. Akun Apple

- [x] Daftar [Apple Developer Program](https://developer.apple.com/programs/) (US$99 per tahun). Apple ID gratis tidak bisa publish.
- [x] Tunggu akun disetujui (bisa beberapa hari).

Akun perorangan menampilkan nama asli Anda sebagai penjual di App Store.

## 2. Yang harus dibereskan di aplikasi

- [x] **Hapus akun dari dalam aplikasi** (wajib, guideline 5.1.1(v)). Kode sudah ada; tinggal deploy `google-token` dan `web/privacy.html`, lalu uji dengan akun percobaan. Isinya:
  - Tombol **Hapus akun** di Profil, dengan konfirmasi.
  - Edge Function yang mencabut token Google, menghapus data dan sampul buku, lalu menghapus user. File di Google Drive tidak disentuh.
  - Perbarui `web/privacy.html`.
- [x] **Login Google di dalam aplikasi** (guideline 4). Kode sudah dikembalikan ke browser dalam aplikasi untuk iOS (ditutup otomatis setelah login). Tinggal diuji di iPhone.
- [ ] **Sign in with Apple** (guideline 4.8). Keputusan: kirim pertama **tanpa** login Apple, dengan alasan pengecualian di catatan review (bagian 8). Reviewer belum tentu menerimanya; kalau ditolak karena 4.8, tambahkan Sign in with Apple (akses Drive tetap butuh login Google).
- [ ] **Kontak di Kebijakan Privasi.** `web/privacy.html` menunjuk ke repo `agusabdulrahman/pustaka-drive`, sedangkan remote sekarang `keeppage`. Pastikan link bisa dibuka publik, atau ganti dengan email kontak.
- [x] **Export compliance.** Tambahkan `ITSAppUsesNonExemptEncryption` = `false` di `ios/Runner/Info.plist` (aplikasi hanya memakai HTTPS), supaya tidak ditanya di setiap upload.
- [x] **Versi.** Ubah `version` di `pubspec.yaml` dari `0.1.0+1` ke `1.0.0+1`. Nomor build (`+n`) harus naik di setiap upload.

Langganan Pro tetap mati (`ENABLE_SUBSCRIPTIONS` tidak diisi) untuk rilis pertama.

## 3. Google dan Supabase

- [x] Google Cloud → OAuth consent screen berstatus **In production**, supaya bukan hanya test user yang bisa login.
- [x] Supabase → Redirect URLs berisi `io.supabase.pustakadrive://login-callback` (sudah ada).

## 4. App Store Connect

- [x] Buat app baru di [App Store Connect](https://appstoreconnect.apple.com) dengan bundle ID `app.keeppage.reader`.
- [x] Buat **App Store Connect API key** (Users and Access → Integrations, akses App Manager). Simpan file `.p8`; hanya bisa diunduh sekali. Jangan masukkan ke git.

## 5. Codemagic ke TestFlight

- [x] Codemagic → Team integrations → App Store Connect: masukkan API key.
- [x] Siapkan sertifikat distribusi dan provisioning profile (Codemagic → Code signing identities).
- [x] Tambahkan workflow kedua di `codemagic.yaml` yang menjalankan `flutter build ipa` dengan signing `app_store` dan mengunggah ke TestFlight. Workflow `ios-sideload` tetap dipakai untuk uji cepat.
- [ ] Jalankan, lalu pasang dari TestFlight.

## 6. Uji di TestFlight

- [ ] Login dan logout Google.
- [ ] Import PDF dan EPUB, dari perangkat dan dari Google Drive lewat Files.
- [ ] Baca, tutup, buka lagi: posisi tersimpan.
- [ ] Highlight dan catatan.
- [ ] Hapus buku dan hapus akun.
- [ ] Tampilan di iPad, termasuk landscape.

## 7. Halaman toko

- [ ] Nama, subjudul, deskripsi, kata kunci.
- [ ] Kategori (Books) dan rating umur.
- [ ] Screenshot iPhone 6,9" dan iPad 13".
- [ ] URL Kebijakan Privasi dan URL dukungan.
- [ ] **App Privacy**: isi sesuai data yang disimpan (nama, email, ID pengguna, metadata buku, highlight, statistik baca). Cocokkan dengan `web/privacy.html`.

## 8. Kirim review

- [ ] Sediakan akun Google khusus reviewer berisi beberapa buku contoh. Pastikan login-nya tidak meminta verifikasi tambahan.
- [ ] Catatan review: jelaskan bahwa buku dibaca dari Google Drive milik pengguna, cara menambah buku, dan bahwa aplikasi hanya meminta akses `drive.file`. Sertakan teks ini (guideline 4.8):

  > Keeppage is a reader for ebooks stored in the user's own Google Drive. Signing in with Google is required to access those files, so under Guideline 4.8 it is a client for a specific third-party service.

- [ ] Pilih build dari TestFlight, lalu **Submit for Review**.

Kalau ditolak, baca nomor guideline di pesan Apple, perbaiki, naikkan nomor build, lalu kirim lagi.
