-- Google refresh tokens for the Drive API, one per user.
-- Written and read only by the `google-token` Edge Function (service role).
-- The token is encrypted (AES-GCM) in the function before it is stored.

create table public.google_tokens (
  user_id uuid primary key references auth.users (id) on delete cascade,
  refresh_token_encrypted text not null,
  scope text,
  updated_at timestamptz not null default now()
);

-- RLS on with no policies: the Data API (anon / authenticated) can never
-- read or write this table. service_role bypasses RLS.
alter table public.google_tokens enable row level security;
revoke all on public.google_tokens from anon, authenticated;

comment on table public.google_tokens is
  'Encrypted Google refresh tokens. Service role only (google-token Edge Function).';
