-- Baseera: contact capture, CRM (status / follow-up / notes) and Meta Pixel settings

-- 1) Contact capture + CRM fields on submissions
alter table public.baseera_submissions
  add column if not exists contact_name text,
  add column if not exists phone text,
  add column if not exists email text,
  add column if not exists status text not null default 'new',
  add column if not exists next_follow_up date,
  add column if not exists updated_at timestamptz not null default now();

alter table public.baseera_submissions
  add constraint baseera_status_valid check (status in ('new','contacted','interested','client','not_interested')),
  add constraint baseera_contact_lengths check (
    char_length(coalesce(contact_name,'')) <= 120 and
    char_length(coalesce(phone,'')) <= 25 and
    char_length(coalesce(email,'')) <= 200
  );

create index if not exists baseera_submissions_status_idx on public.baseera_submissions (status);
create index if not exists baseera_submissions_created_idx on public.baseera_submissions (created_at desc);

-- Visitors: insert only, must include contact details, cannot set CRM fields
drop policy if exists "baseera: anyone can submit" on public.baseera_submissions;
create policy "baseera: anyone can submit" on public.baseera_submissions
  for insert to anon, authenticated
  with check (
    char_length(business_name) > 0
    and total_pct between 0 and 100
    and char_length(trim(coalesce(contact_name,''))) >= 2
    and phone ~ '^\+[0-9]{8,15}$'
    and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'
    and status = 'new'
    and next_follow_up is null
  );

-- Admins: update CRM fields
grant update (status, next_follow_up, updated_at, contact_name, phone, email) on public.baseera_submissions to authenticated;
drop policy if exists "baseera: admins update submissions" on public.baseera_submissions;
create policy "baseera: admins update submissions" on public.baseera_submissions
  for update to authenticated
  using (exists (select 1 from public.baseera_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.baseera_admins a where a.user_id = (select auth.uid())));

-- 2) CRM notes / activity log
create table if not exists public.baseera_lead_notes (
  id uuid primary key default gen_random_uuid(),
  submission_id uuid not null references public.baseera_submissions(id) on delete cascade,
  kind text not null default 'note' check (kind in ('note','status','contact')),
  body text not null check (char_length(body) between 1 and 4000),
  author_id uuid default auth.uid(),
  author_email text,
  created_at timestamptz not null default now()
);
create index if not exists baseera_lead_notes_sub_idx on public.baseera_lead_notes (submission_id, created_at desc);
alter table public.baseera_lead_notes enable row level security;
revoke all on public.baseera_lead_notes from anon, authenticated;
grant select, insert, delete on public.baseera_lead_notes to authenticated;
create policy "baseera notes: admins read" on public.baseera_lead_notes for select to authenticated
  using (exists (select 1 from public.baseera_admins a where a.user_id = (select auth.uid())));
create policy "baseera notes: admins add" on public.baseera_lead_notes for insert to authenticated
  with check (exists (select 1 from public.baseera_admins a where a.user_id = (select auth.uid())) and author_id = (select auth.uid()));
create policy "baseera notes: admins delete" on public.baseera_lead_notes for delete to authenticated
  using (exists (select 1 from public.baseera_admins a where a.user_id = (select auth.uid())));

-- 3) Site settings (Meta Pixel)
create table if not exists public.baseera_settings (
  key text primary key check (key in ('meta_pixel_id','meta_pixel_enabled')),
  value text not null default '',
  updated_at timestamptz not null default now(),
  updated_by uuid default auth.uid(),
  constraint baseera_pixel_id_format check (key <> 'meta_pixel_id' or value ~ '^[0-9]{0,20}$'),
  constraint baseera_pixel_enabled_format check (key <> 'meta_pixel_enabled' or value in ('true','false'))
);
alter table public.baseera_settings enable row level security;
revoke all on public.baseera_settings from anon, authenticated;
grant select on public.baseera_settings to anon, authenticated;
grant insert, update on public.baseera_settings to authenticated;
create policy "baseera settings: public read" on public.baseera_settings for select to anon, authenticated using (true);
create policy "baseera settings: admins insert" on public.baseera_settings for insert to authenticated
  with check (exists (select 1 from public.baseera_admins a where a.user_id = (select auth.uid())));
create policy "baseera settings: admins update" on public.baseera_settings for update to authenticated
  using (exists (select 1 from public.baseera_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.baseera_admins a where a.user_id = (select auth.uid())));
insert into public.baseera_settings (key, value) values ('meta_pixel_id',''), ('meta_pixel_enabled','false')
  on conflict (key) do nothing;
