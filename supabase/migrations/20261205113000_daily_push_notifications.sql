-- Migration: 20261205113000_daily_push_notifications.sql
-- Description: Daily 11:00 AM IST Push Notification templates, FCM device token registry, send logs, and pg_cron scheduler.

-- 1. Device Push Tokens Registry (for analytics & targeted/fallback sends)
create table if not exists public.device_push_tokens (
  id uuid primary key default gen_random_uuid(),
  school_id text not null default 'mdrs_dorigudda',
  fcm_token text not null unique,
  platform text not null default 'android',
  app_version text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists device_push_tokens_school_idx
  on public.device_push_tokens (school_id);

alter table public.device_push_tokens enable row level security;

drop policy if exists "device_tokens_insert_all" on public.device_push_tokens;
create policy "device_tokens_insert_all"
  on public.device_push_tokens
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "device_tokens_update_all" on public.device_push_tokens;
create policy "device_tokens_update_all"
  on public.device_push_tokens
  for update
  to anon, authenticated
  using (true)
  with check (true);

-- Only privileged service_role should read raw device FCM tokens
drop policy if exists "device_tokens_select_service" on public.device_push_tokens;
create policy "device_tokens_select_service"
  on public.device_push_tokens
  for select
  to service_role
  using (true);

-- 2. Rotating Daily 11:00 AM Nostalgic Messages Table
create table if not exists public.daily_notification_templates (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  route text not null default 'iconic_moments',
  is_active boolean not null default true,
  last_sent_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.daily_notification_templates enable row level security;

drop policy if exists "notification_templates_service_all" on public.daily_notification_templates;
create policy "notification_templates_service_all"
  on public.daily_notification_templates
  for all
  to service_role
  using (true)
  with check (true);

-- Seed nostalgic MDRS Dorigudda morning notifications
insert into public.daily_notification_templates (title, body, route)
select v.title, v.body, v.route
from (
  values
    ('MDRS Morning Bell ✨', '11:00 AM break memories! Open MDRS to read & share today''s Iconic Moments.', 'iconic_moments'),
    ('Missing Hostel Days? 🏡', 'Remember Dorigudda morning study hours & corridor laughs? Drop a note for your batch!', 'iconic_moments'),
    ('Alumni Spotlight 🌟', 'See where your MDRS classmates are today — reconnect in the People directory!', 'people'),
    ('Share Your Iconic Moment 📝', 'Have a funny classroom or Madhu Anna / Raju Anna story? Post it for all students!', 'iconic_moments'),
    ('Farewell Shirt Signatures ✍️', 'Check out your friends'' farewell uniform autographs and add your own message!', 'farewell_shirt'),
    ('Sunday Ground Cricket 🏏', 'From dusty pitch victories to PT sir whistles — relive A Day at MDRS now.', 'day_at_mdrs'),
    ('Campus Throwback Gallery 📸', 'Tap to uncover today''s surprise memory from our 18-photo campus archive!', 'gallery'),
    ('Backbenchers & Toppers 👑', 'Check your batch zone in Students Zone — nominate & celebrate campus legends!', 'students_zone'),
    ('Voice of Our Teachers 🎙️', 'Tap Teachers Soundboard for iconic classroom dialogues we''ll never forget.', 'teachers'),
    ('Who Won Most Iconic? 🏆', 'Cast your vote in Class Voting and see how your batch voted!', 'voting')
) as v(title, body, route)
where not exists (select 1 from public.daily_notification_templates);

-- 3. Send History Logs (visible to admin in Supabase Table Editor)
create table if not exists public.notification_send_logs (
  id uuid primary key default gen_random_uuid(),
  template_id uuid references public.daily_notification_templates(id) on delete set null,
  title text not null,
  body text not null,
  topic text not null default 'mdrs_daily_all',
  status text not null,
  provider_response jsonb,
  sent_at timestamptz not null default now()
);

alter table public.notification_send_logs enable row level security;

drop policy if exists "notification_logs_service_all" on public.notification_send_logs;
create policy "notification_logs_service_all"
  on public.notification_send_logs
  for all
  to service_role
  using (true)
  with check (true);

-- 4. Enable pg_cron + pg_net extensions (available on Supabase Free Tier)
create extension if not exists pg_cron;
create extension if not exists pg_net;

-- 5. Daily 11:00 AM IST Schedule (11:00 AM IST = 05:30 UTC -> '30 5 * * *')
-- After deploying `send-daily-notification` with secrets FIREBASE_SERVICE_ACCOUNT_JSON & CRON_SECRET,
-- replace YOUR_CRON_SECRET below and run this block once in Supabase SQL Editor:
/*
select cron.schedule(
  'mdrs_daily_11am_ist_push',
  '30 5 * * *',
  $$
  select net.http_post(
    url := 'https://rzctidqkprksrzrxewvn.supabase.co/functions/v1/send-daily-notification',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', 'YOUR_CRON_SECRET'
    ),
    body := '{}'::jsonb
  );
  $$
);
*/
do $$
declare
  v_job_id bigint;
begin
  select jobid into v_job_id from cron.job where jobname = 'mdrs_daily_11am_ist_push';
  if v_job_id is not null then
    perform cron.unschedule(v_job_id);
  end if;
exception
  when undefined_table then null;
  when insufficient_privilege then null;
end $$;

notify pgrst, 'reload schema';
