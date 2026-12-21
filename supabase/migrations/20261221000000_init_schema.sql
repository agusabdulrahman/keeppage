-- PustakaDrive: initial schema (BYOS — ebook files stay in the user's Google Drive,
-- the database only keeps references, reading position, notes and reading sessions).
-- Based on docs/be/code.sql, adjusted to the v2 design (docs/design-templates).

-- ============================================================
-- 1. Tables
-- ============================================================

-- Profile & reader preferences (one row per auth user)
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  avatar_url text,
  drive_folder_id text,                         -- ID of the "PustakaDrive/" folder in Google Drive
  reader_theme text not null default 'light'
    check (reader_theme in ('light', 'sepia', 'dark')),
  reader_font_size numeric(4, 1) not null default 16.5
    check (reader_font_size between 14 and 23),
  daily_goal_minutes int not null default 20 check (daily_goal_minutes > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Book metadata; the file itself is a Google Drive file (scope drive.file)
create table public.books (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  drive_file_id text not null,
  title text not null check (length(title) > 0),
  author text,
  format text not null check (format in ('pdf', 'epub')),
  category text,                                -- e.g. "Desain", shown on the continue-reading card
  file_size_bytes bigint check (file_size_bytes >= 0),
  -- Generated cover (design: gradient + small label); cover_url when a real cover exists
  cover_label text,                             -- e.g. "STOISISME"
  cover_colors text[] not null default array['#334155', '#1E293B', '#0B0F19'],
  cover_url text,
  total_pages int not null default 0 check (total_pages >= 0),
  current_page int not null default 0 check (current_page >= 0),   -- PDF position
  last_epub_cfi text,                                               -- EPUB position
  progress_percent numeric(5, 2) not null default 0
    check (progress_percent between 0 and 100),
  open_count int not null default 0 check (open_count >= 0),       -- "Sering Dibaca" shelf
  is_favorite boolean not null default false,
  last_read_at timestamptz,                                         -- "10 mnt lalu", "Belum pernah"
  created_at timestamptz not null default now(),                    -- "Baru Ditambahkan" shelf
  updated_at timestamptz not null default now(),
  unique (user_id, drive_file_id),
  unique (id, user_id)                          -- target for the composite FKs below
);

-- Highlights & notes ("Catatan" page)
create table public.highlights (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  book_id uuid not null,
  quote_text text not null check (length(quote_text) > 0),
  note_text text,
  color text not null default 'amber'
    check (color in ('amber', 'blue', 'green', 'pink')),   -- design accents: amber / brand / emerald
  page_number int check (page_number > 0),
  epub_cfi text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- the book must belong to the same user
  foreign key (book_id, user_id) references public.books (id, user_id) on delete cascade
);

-- Reading sessions ("Statistik": streak, pages, duration, 9-week heatmap)
create table public.reading_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  book_id uuid not null,
  read_date date not null default current_date,
  duration_minutes int not null default 0 check (duration_minutes >= 0),
  pages_read int not null default 0 check (pages_read >= 0),
  created_at timestamptz not null default now(),
  foreign key (book_id, user_id) references public.books (id, user_id) on delete cascade
);

-- ============================================================
-- 2. Indexes (dashboard queries + FK columns + RLS columns)
-- ============================================================
create index books_user_last_read_idx on public.books (user_id, last_read_at desc nulls last);
create index books_user_created_idx on public.books (user_id, created_at desc);
create index highlights_user_created_idx on public.highlights (user_id, created_at desc);
create index highlights_book_user_idx on public.highlights (book_id, user_id);
create index reading_sessions_user_date_idx on public.reading_sessions (user_id, read_date desc);
create index reading_sessions_book_user_idx on public.reading_sessions (book_id, user_id);

-- ============================================================
-- 3. updated_at trigger
-- ============================================================
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_set_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger books_set_updated_at before update on public.books
  for each row execute function public.set_updated_at();
create trigger highlights_set_updated_at before update on public.highlights
  for each row execute function public.set_updated_at();

-- ============================================================
-- 4. Row Level Security — every user only sees their own rows
-- ============================================================
alter table public.profiles enable row level security;
alter table public.books enable row level security;
alter table public.highlights enable row level security;
alter table public.reading_sessions enable row level security;

-- profiles: created by the signup trigger, so users only read and update
create policy "profiles: read own" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);
create policy "profiles: update own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- books
create policy "books: read own" on public.books
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "books: insert own" on public.books
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "books: update own" on public.books
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "books: delete own" on public.books
  for delete to authenticated using ((select auth.uid()) = user_id);

-- highlights
create policy "highlights: read own" on public.highlights
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "highlights: insert own" on public.highlights
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "highlights: update own" on public.highlights
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "highlights: delete own" on public.highlights
  for delete to authenticated using ((select auth.uid()) = user_id);

-- reading_sessions
create policy "reading_sessions: read own" on public.reading_sessions
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "reading_sessions: insert own" on public.reading_sessions
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "reading_sessions: update own" on public.reading_sessions
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "reading_sessions: delete own" on public.reading_sessions
  for delete to authenticated using ((select auth.uid()) = user_id);

-- ============================================================
-- 5. Privileges — only signed-in users reach these tables via the Data API
-- ============================================================
revoke all on public.profiles, public.books, public.highlights, public.reading_sessions
  from anon;
grant select, update on public.profiles to authenticated;
grant select, insert, update, delete
  on public.books, public.highlights, public.reading_sessions to authenticated;

-- ============================================================
-- 6. Daily reading stats view (heatmap & streak). security_invoker keeps RLS in force.
-- ============================================================
create view public.daily_reading_stats
with (security_invoker = true) as
select
  user_id,
  read_date,
  sum(duration_minutes)::int as minutes,
  sum(pages_read)::int as pages,
  count(distinct book_id)::int as books
from public.reading_sessions
group by user_id, read_date;

revoke all on public.daily_reading_stats from anon;
grant select on public.daily_reading_stats to authenticated;

-- ============================================================
-- 7. Create a profile automatically when a user signs up
-- ============================================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, avatar_url)
  values (
    new.id,
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'avatar_url'
  );
  return new;
end;
$$;

-- Only the auth trigger may run it, not API clients
revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
