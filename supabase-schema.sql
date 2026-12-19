-- اجرا در Supabase SQL Editor
create extension if not exists pgcrypto;

create table if not exists public.participants (
  id uuid primary key references auth.users(id) on delete cascade,
  anonymous_code text not null unique,
  profile jsonb not null,
  created_at timestamptz not null default now()
);

create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  participant_id uuid not null references public.participants(id) on delete cascade,
  anonymous_code text not null,
  answers jsonb not null,
  scoring_status text not null default 'pending_confirmation',
  created_at timestamptz not null default now()
);
create index if not exists submissions_participant_idx on public.submissions(participant_id);
create index if not exists submissions_created_idx on public.submissions(created_at desc);

alter table public.participants enable row level security;
alter table public.submissions enable row level security;

-- دانشجو فقط پروفایل و پاسخ‌های متعلق به حساب ناشناس خودش را می‌بیند.
create policy "participant reads own profile" on public.participants
for select to authenticated using (auth.uid() = id);
create policy "participant inserts own profile" on public.participants
for insert to authenticated with check (auth.uid() = id);
create policy "participant updates own profile" on public.participants
for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

create policy "participant inserts own submission" on public.submissions
for insert to authenticated with check (auth.uid() = participant_id);
create policy "participant reads own submissions" on public.submissions
for select to authenticated using (auth.uid() = participant_id);

-- مدیر فقط با نقش server-managed در JWT به همه داده‌ها دسترسی دارد.
create policy "admin reads all participants" on public.participants
for select to authenticated using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy "admin reads all submissions" on public.submissions
for select to authenticated using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

-- دسترسی عمومی/anon به جداول داده‌ها داده نشود.
revoke all on public.participants from anon;
revoke all on public.submissions from anon;
grant select, insert, update on public.participants to authenticated;
grant select, insert on public.submissions to authenticated;
