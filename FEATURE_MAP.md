# Feature Map

> A map of features from the user's point of view, so AI coding agents and developers share the same vocabulary during *runtime verification*.
> For each feature fill in: **where** (route/screen), **how to try it** (steps), **expected result**, and a **marker** (`data-testid` / `Key` / selector) so the agent never has to guess.
> UI reference: `docs/design-templates/PustakaDrive-v2-Mobile.html` (mobile) and `PustakaDrive-v2.html` (web).

## Running the App

- Mobile: `flutter run` (emulator/device)
- Web: `flutter run -d chrome` or `flutter run -d chrome --web-port=3000 --dart-define-from-file=config/supabase.json`
- Layout switch: width < 900px → mobile layout (`Key('layout-mobile')`), width ≥ 900px → web layout (`Key('layout-web')`). Resize the browser window to see both.
- Supabase: `flutter run --dart-define-from-file=config/supabase.json` (copy `config/supabase.example.json`). Without it the app runs on sample data.
- Data: signed in → books from Supabase `public.books`; not signed in → sample data in `lib/data/library_controller.dart`.

## Navigation

| Feature | Location | How to try | Expected result | Marker |
|---|---|---|---|---|
| Bottom nav (mobile) | all pages, < 900px | Tap Beranda / Rak / Statistik / Catatan / Profil | Page switches, active tab dark with blue dot | `Key('nav-<route>')` |
| Sidebar (web) | all pages, ≥ 900px | Click a nav item | Page switches, item highlighted | `Key('sidebar')`, `Key('nav-<route>')` |
| Sidebar smart shelves (web) | sidebar | Click **Sedang Dibaca** | Goes to Beranda with that filter | `Key('sidebar-shelf-<name>')` |

## Pages

| Feature | Location | How to try | Expected result | Marker |
|---|---|---|---|---|
| Splash | app start | Open or reload the app | Logo and "Keeppage" animate in (1s per part) with the signature sound (silent on web until the page allows audio, and when the phone is muted), fade out after about 2.5s, then onboarding / login / Beranda | `Key('splash')` |
| Continue reading | Beranda | Open app | Mobile: 1 card; web: 2 cards side by side | `Key('continue-<bookId>')` |
| Shelf filter | Beranda | Tap a pill (e.g. **Belum Disentuh**) | Grid shows only matching books | `Key('shelf-<name>')` |
| Book grid | Beranda, Rak | Resize window | 2 cols (phone) → 3/4/5 cols (web) | `Key('book-<bookId>')` |
| Cover spinner | signed in, Rak | Add a book; then close and reopen the app | The new card spins until its cover is ready; books already on the shelf never spin at start | `Key('cover-loading')` |
| Delete book | signed in, Rak | Tap **⋮** on a book → **Hapus buku** → **Hapus**; tap **Urungkan** within 5s. Or **⋮** → **Pilih beberapa** → tick books → **Hapus n buku** | Book leaves Rak; **Urungkan** brings it back; otherwise it and its highlights are deleted after 5s, the file stays in Drive. Selection mode hides the bottom nav; **Batal** or Back leaves it | `Key('book-menu-<bookId>')`, `Key('book-menu-delete')`, `Key('book-delete-confirm')`, `Key('select-delete')` |
| Empty shelf | account without books | Sign in with a new account, or delete every book; open Beranda and Rak | "Rak masih kosong" with **Tambah buku** (on Beranda it goes to Rak); no sample books | `Key('shelf-empty')`, `Key('shelf-empty-add')` |
| Statistics | Statistik | Open tab | Signed out: design sample numbers. Signed in: real streak, pages, hours and 9-week heatmap from `reading_sessions` (all 0 for a new account) | `Key('stats-heatmap')` |
| Reading sessions | signed in, any Drive book | Open a book, read ≥ 1 min or turn pages, Tutup, go to Statistik | Today's heatmap cell darkens, pages/hours go up; `books.open_count` +1 per opening (5+ → shelf **Sering Dibaca**) | `Key('stats-heatmap')`, `Key('shelf-Sering Dibaca')` |
| Highlights | Catatan | Tap **Salin .md**; signed in: tap the trash icon on a card | Markdown of all highlights (grouped by book) in the clipboard + toast "Highlight disalin (.md)"; deleted card disappears. Signed in with none: empty state | `Key('notes-copy-md')`, `Key('highlight-delete-<id>')`, `Key('notes-empty')` |
| Open a highlight | signed in, Catatan | Tap **Buka Bab n →** / **Buka Hal n →** on a card, then close; or tap **Kembali ke …**; or read on | The book opens at that place with **Kembali ke …**; the earlier position is kept until about 2 pages (EPUB: 2 screens or 2 chapters) are read from there | `Key('highlight-open-<id>')` |
| Save a highlight | signed in, EPUB reader | Select text (drag / long press) → **Highlight** → pick a color, type a note → **Simpan** | Toast "Highlight disimpan"; the passage is coloured in the text (also after reopening) without the page jumping; it appears first on Catatan with "Bab n" | `Key('epub-highlight')`, `Key('highlight-sheet')`, `Key('highlight-save')` |
| Free limits (off until Play Store) | Android/iOS with `ENABLE_SUBSCRIPTIONS` and a RevenueCat key, not Pro | Start 2 books, then open a third; open Statistik | Dialog "Batas buku aktif"; Statistik shows the lock card; both offer the paywall. Web has no limits | `Key('book-limit')`, `Key('pro-locked')` |
| Profil | Profil tab | Open the tab; tap **Verifikasi Ulang**, **Kelola File**, **Ekspor Semua Catatan (.md)** | Account card (Free/Pro); toast "Koneksi Drive terverifikasi!"; Google Drive opens; Markdown of all highlights in the clipboard | `Key('profile-account')`, `Key('drive-verify')`, `Key('drive-manage')`, `Key('export-notes')` |
| Delete account | Profil (signed in) | Tap **Hapus akun** → **Hapus akun** (use a test account) | Spinner, then signed out with toast "Akun dihapus"; signing in again shows an empty shelf; files stay in Drive. **Batal** changes nothing | `Key('delete-account')`, `Key('delete-account-confirm')` |
| Google sign-in | Profil (Supabase configured, signed out) | Tap **Masuk dengan Google**, pick a test-user account | Back in the app signed in: Profil page shows your email, sidebar shows your name, books load from Supabase | `Key('sign-in-google')`, `Key('drive-account-email')`, `Key('sign-out')` |
| Drive picker | Rak **Import** | Open, tap **Pilih** | Mobile: bottom sheet; web: dialog. File shows "Added", book appears first in the grid | `Key('library-import')`, `Key('drive-picker')`, `Key('picker-add-<fileId>')` |
| Add book (signed in, web) | Rak **Import** | Sheet **Tambah buku** → **Upload dari perangkat** (pick PDF/EPUB) or **Pilih dari Google Drive** | Upload: file lands in Drive folder "Keeppage" and in Rak. Drive: Google Picker. In the installed PWA the Picker opens in a browser tab (`?pick=drive`), closes when done, and the PWA reloads the shelf on return. On iPhone/iPad the sheet marks Upload as recommended and says the Picker needs cross-site tracking allowed | `Key('add-book-sheet')`, `Key('add-upload-device')`, `Key('add-pick-drive')` |
| Add book (Android / iOS app) | signed in, Rak **Import** | Pick PDF/EPUB in the system file picker (Drive is listed there too; on iOS through Files, when the Google Drive app is installed) | No sheet and no browser; the file is uploaded to the Drive folder "Keeppage" and appears in Rak | — |
| First load (signed in) | Open the app with a signed-in account | Open, watch Beranda | A spinner, then your own books; the sample books never appear | `Key('library-loading')` |
| Offline start (signed in) | Open with a signed-in account and no connection | Open in airplane mode; turn the network back on; tap **Coba lagi** | "Tidak bisa terhubung" instead of an empty shelf, then your books | `Key('library-error')`, `Key('library-retry')` |
| Offline reading | signed in, open a Drive book with no connection | Airplane mode, tap a book; turn the network on; **Coba lagi** | "Tidak bisa terhubung" with no technical text, then the book; on a slow network "Koneksi lambat, tunggu sebentar." after 8s | `Key('reader-retry')`, `Key('reader-slow')` |
| Reader | tap any book | Next / Prev, A− / A+, theme dot | Page info updates (+/−1 page; demo books have 5 pages), font size changes, theme cycles light → sepia → dark | `Key('reader-view')`, `Key('reader-next')`, `Key('reader-page-info')`, `Key('reader-theme')` |
| PDF highlight | signed in, PDF with text | Long press / drag to select → **Highlight** → color, note → **Simpan**; close and reopen | The passage is coloured on the page; it appears on Catatan with "Hal n"; deleting it there removes the colour | `Key('pdf-highlight')`, `Key('highlight-sheet')` |
| PDF reader (Drive) | signed in, tap a PDF book | Wait for "Memuat dari Google Drive…", scroll, Next / Prev, Tutup | Real PDF pages; `Hal x / y · n%`; reopening starts at the saved page | `Key('pdf-reader-view')`, `Key('reader-page-info')` |
| EPUB reader (Drive) | signed in, tap an EPUB book | Scroll a chapter, **Bab berikutnya →**, A− / A+, theme dot, Tutup, open again | Chapter text in Lora; `Bab x / y · n%`; reopening returns to the same chapter and scroll position; card progress updated | `Key('epub-reader-view')`, `Key('epub-chapter')`, `Key('reader-next')` |
| Drive token renewal | signed in | Reload the page (F5), open a Drive book | Opens without a new Google sign-in (token renewed by Edge Function `google-token`) | `Key('reader-reauth')` must NOT appear |

## Critical Flows (must be checked when touched)

1. **Open app → tap "Lanjut Baca" card → Berikutnya → Tutup → progress on the card has increased.**
2. **Add a book from the Drive picker → it appears at the top of Rak.**
3. **Open an EPUB from Drive → read to a later chapter → Tutup → open it again → same chapter and position.**
4. **Resize the web window across 900px → layout switches between sidebar and bottom nav without losing the current page.**

## Error Signals to Check

- `flutter run` console: no red exceptions or stack traces.
- No overflow (yellow/black striped) banners on screen, especially at narrow widths.
