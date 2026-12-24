# Fitur

Status: ✅ selesai · 🟡 sebagian (ada bagian yang belum berfungsi) · ⬜ belum · 🚫 disembunyikan

Artboard = nama file desain di `docs/design-templates/` (`<Artboard>.html`). `Mobile` = `PustakaDrive-v2-Mobile`, `Web` = `PustakaDrive-v2`. Tanda `—` berarti halaman itu tidak ada di desain.

Path file relatif terhadap `lib/`. Cara menguji tiap fitur ada di [`FEATURE_MAP.md`](../FEATURE_MAP.md).

| Halaman | Artboard | File | Status |
| --- | --- | --- | --- |
| Splash | — | `pages/splash_page.dart` | ✅ |
| Onboarding | — | `pages/onboarding_page.dart` | ✅ |
| Login | — | `pages/login_page.dart` | ✅ |
| Beranda | Mobile, Web | `pages/home_page.dart` | ✅ |
| Rak (Perpustakaan) | Mobile, Web | `pages/other_pages.dart` | 🟡 |
| Statistik | Mobile, Web | `pages/other_pages.dart` | ✅ |
| Catatan | Mobile, Web | `pages/other_pages.dart` | ✅ |
| Profil | Mobile, Web | `pages/profile_page.dart` | 🟡 |
| Tambah buku | — | `widgets/add_book_sheet.dart` | 🟡 |
| Drive Picker (data contoh) | Mobile, Web | `widgets/drive_picker.dart` | ✅ |
| Reader (data contoh) | Mobile, Web | `pages/reader_page.dart` | ✅ |
| Reader PDF | — | `pages/pdf_reader_page.dart` | ✅ |
| Reader EPUB | — | `pages/epub_reader_page.dart` | 🟡 |
| Langganan Pro | — | `data/subscription_service.dart` | 🚫 di web |

## Rincian

### Masuk
- ✅ Splash dengan animasi dan suara.
- ✅ Onboarding tiga slide, bisa dilewati.
- ✅ Masuk dengan Google, atau melihat rak contoh tanpa masuk.

### Beranda
- ✅ Kartu "Lanjut Baca" (1 di HP, 2 di web).
- ✅ Filter Smart Shelves.
- ✅ Indikator memuat selagi buku pengguna diambil.

### Rak
- ✅ Grid buku, 2 sampai 5 kolom sesuai lebar layar.
- ✅ Tombol **Import**.
- ✅ Hapus buku dari rak (file di Drive tetap ada).
- ✅ Tampilan rak kosong untuk akun tanpa buku.

### Statistik
- ✅ Streak, halaman, jam baca, dan heatmap 9 minggu dari sesi baca.
- ✅ Dikunci untuk akun gratis di Android/iOS (lihat Langganan Pro).

### Catatan
- ✅ Daftar highlight per buku.
- ✅ Hapus highlight.
- ✅ Salin semua highlight sebagai Markdown.

### Profil
- ✅ Kartu akun, keluar dari akun.
- 🟡 Hapus akun beserta datanya. Perlu Edge Function `google-token` versi baru; belum diuji ke server.
- ✅ Kelola File (membuka Google Drive).
- ✅ Ekspor semua catatan (.md).
- ✅ Link Kebijakan Privasi dan Ketentuan Layanan.
- 🟡 **Verifikasi Ulang**: hanya menampilkan pesan berhasil, koneksi Drive tidak diperiksa.

### Tambah buku
- ✅ Upload PDF/EPUB dari perangkat ke folder `Keeppage` di Drive (web).
- ✅ Pilih dari Google Drive (web). Di iPhone/iPad perlu mengizinkan pelacakan lintas situs.
- 🟡 Tambah buku di aplikasi Android: Import langsung membuka pemilih file (termasuk Google Drive), tanpa pindah ke web. Belum diuji di perangkat.
- 🟡 Tambah buku di aplikasi iOS: Import membuka aplikasi Files, sama seperti Android. Belum diuji di perangkat.

### Reader
- ✅ PDF dari Drive, posisi baca tersimpan.
- ✅ EPUB dari Drive: bab, ukuran huruf, tema, posisi baca tersimpan.
- ✅ Membuat highlight dan catatan di EPUB.
- ✅ Highlight diberi warna di dalam teks EPUB.
- ⬜ Gambar dan tabel di EPUB.
- 🟡 Highlight di PDF (PDF berisi teks; hasil scan tidak bisa diblok). Belum diuji di perangkat.
- ⬜ EPUB ber-DRM.

### Langganan Pro
- 🚫 Disembunyikan sampai app ada di Play Store. Nyalakan dengan `"ENABLE_SUBSCRIPTIONS": true` dan key `goog_...` di `config/supabase.json`.
- ✅ Paywall, pulihkan pembelian, dan Customer Center (Android/iOS dengan key RevenueCat).
- ✅ Batas 2 buku aktif dan Statistik terkunci untuk akun gratis.
- 🚫 Di web disembunyikan, tanpa batasan.
