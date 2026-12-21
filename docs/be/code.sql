-- 1. Ekstensi untuk UUID
create extension if not exists "pgcrypto";

-- 2. Tabel Profil & Pengaturan User
create table public.profiles (
  id uuid references auth.users on delete cascade primary key,
  display_name text,
  avatar_url text,
  drive_folder_id text,              -- ID folder "PustakaDrive/" di Google Drive user
  preferred_theme text default 'sepia' check (preferred_theme in ('light', 'sepia', 'dark')),
  daily_goal_minutes int default 20,
  updated_at timestamptz default now()
);

-- 3. Tabel Metadata Buku (BYOS: Referensi ke Google Drive)
create table public.books (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  drive_file_id text not null,       -- ID unik dari Google Drive API (scope drive.file)
  title text not null,
  author text,
  format text not null check (format in ('pdf', 'epub')),
  file_size_bytes bigint,
  cover_url text,                    -- Thumbnail URL atau base64 kecil/Storage terpisah
  total_pages int default 0,
  last_page_read int default 0,      -- Dipakai untuk PDF
  last_epub_cfi text,                -- Canonical Fragment Identifier untuk EPUB
  progress_percent numeric(5,2) default 0.00,
  open_count int default 0,          -- Untuk Smart Shelf "Sering Dibaca"
  is_favorite boolean default false,
  last_read_at timestamptz,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  unique(user_id, drive_file_id)     -- Mencegah buku yang sama terduplikasi
);

-- 4. Tabel Rak Buku Custom (Shelves)
create table public.shelves (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  name text not null,
  color_hex text default '#0D99FF',
  created_at timestamptz default now()
);

-- 5. Relasi Buku <-> Rak (Many-to-Many)
create table public.book_shelves (
  book_id uuid references public.books on delete cascade not null,
  shelf_id uuid references public.shelves on delete cascade not null,
  added_at timestamptz default now(),
  primary key (book_id, shelf_id)
);

-- 6. Tabel Highlights & Catatan
create table public.highlights (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  book_id uuid references public.books on delete cascade not null,
  quote_text text not null,
  note_text text,
  color text default 'yellow' check (color in ('yellow', 'blue', 'green', 'pink')),
  page_number int,                   -- Posisi PDF
  epub_cfi text,                     -- Posisi EPUB
  created_at timestamptz default now()
);

-- 7. Tabel Sesi Baca (Untuk Heatmap & Reading Streak)
create table public.reading_sessions (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  book_id uuid references public.books on delete cascade not null,
  read_date date default current_date not null,
  duration_minutes int default 0,
  pages_read int default 0,
  created_at timestamptz default now()
);

-- Index agar query dashboard cepat
create index idx_books_user_last_read on public.books(user_id, last_read_at desc);
create index idx_sessions_user_date on public.reading_sessions(user_id, read_date desc);
create index idx_highlights_book on public.highlights(book_id);

-- ============================================================
-- ROW LEVEL SECURITY (RLS) - Wajib agar data antar user aman
-- ============================================================
alter table public.profiles enable row level security;
alter table public.books enable row level security;
alter table public.shelves enable row level security;
alter table public.book_shelves enable row level security;
alter table public.highlights enable row level security;
alter table public.reading_sessions enable row level security;

create policy "Users manage own profile" on public.profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

create policy "Users manage own books" on public.books
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own shelves" on public.shelves
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own book_shelves" on public.book_shelves
  for all using (
    exists (select 1 from public.books b where b.id = book_id and b.user_id = auth.uid())
  ) with check (
    exists (select 1 from public.books b where b.id = book_id and b.user_id = auth.uid())
  );

create policy "Users manage own highlights" on public.highlights
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own sessions" on public.reading_sessions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Auto-create profile saat user baru daftar
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, display_name, avatar_url)
  values (
    new.id,
    new.raw_user_meta_data->>'full_name',
    new.raw_user_meta_data->>'avatar_url'
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
