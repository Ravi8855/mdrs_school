-- Migration: 20261205113000_daily_push_notifications.sql
-- Description: Daily 2x randomized funny & emotional MDRS Push Notifications (Morning within 12 PM + Afternoon/Night 1 PM–9 PM IST),
--              time-of-day templates matching A Day at MDRS, daily schedule lock, FCM tokens, send logs, and pg_cron scheduler.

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

-- 2. Rotating Time-Matched Funny & Emotional One-Line Templates
create table if not exists public.daily_notification_templates (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  route text not null default 'day_at_mdrs',
  slot text not null default 'morning',
  min_minute_ist integer not null default 360,
  max_minute_ist integer not null default 720,
  is_active boolean not null default true,
  last_sent_at timestamptz,
  created_at timestamptz not null default now()
);

-- Safe idempotent upgrades if table already existed from an earlier run
alter table public.daily_notification_templates
  add column if not exists slot text not null default 'morning';
alter table public.daily_notification_templates
  add column if not exists min_minute_ist integer not null default 360;
alter table public.daily_notification_templates
  add column if not exists max_minute_ist integer not null default 720;

alter table public.daily_notification_templates enable row level security;

drop policy if exists "notification_templates_service_all" on public.daily_notification_templates;
create policy "notification_templates_service_all"
  on public.daily_notification_templates
  for all
  to service_role
  using (true)
  with check (true);

-- Remove old placeholder seeds if upgrading from initial single-slot draft
delete from public.daily_notification_templates
where title in (
  'MDRS Morning Bell ✨',
  'Missing Hostel Days? 🏡',
  'Alumni Spotlight 🌟',
  'Share Your Iconic Moment 📝',
  'Farewell Shirt Signatures ✍️',
  'Sunday Ground Cricket 🏏',
  'Campus Throwback Gallery 📸',
  'Backbenchers & Toppers 👑',
  'Voice of Our Teachers 🎙️',
  'Who Won Most Iconic? 🏆'
);

-- Seed 22 realistic one-line funny + emotional templates synced to "A Day at MDRS" timings
insert into public.daily_notification_templates (title, body, route, slot, min_minute_ist, max_minute_ist)
select v.title, v.body, v.route, v.slot, v.min_minute_ist, v.max_minute_ist
from (
  values
    -- MORNING: 7:00 AM - 8:14 AM (420..494) -> 6 AM Wake-up Bell & 8 AM Tea/Khari
    ('MDRS Morning Bell 🔔', '6 AM bell rang hours ago... and we still woke up at 8 just for chai & khari, miss those mornings 🥹', 'day_at_mdrs', 'morning', 420, 494),
    ('8:00 AM Chai & Khari ☕', 'Dip the khari fast before it drowns in the cup — wish our whole batch had one more hostel morning together 💛', 'day_at_mdrs', 'morning', 420, 494),
    ('Hostel Blanket Legends 😂', 'Hiding under the blanket pretending not to hear the 6 AM bell... we''d give anything to wake up at MDRS once more.', 'day_at_mdrs', 'morning', 420, 494),

    -- MORNING: 8:15 AM - 9:44 AM (495..584) -> 8:30 AM Tiffin Rush & 9:00 AM Class / Maths Sir
    ('8:30 AM Tiffin Sprint 🍽️', 'Finishing hot tiffin in 15 mins for the 9 AM class — noisy plates, full hearts, and the purest friendships ❤️', 'day_at_mdrs', 'morning', 495, 584),
    ('9:00 AM Roll Call 🙋', '"Present Sir!" half-dreaming of the hostel pillow — funny how those sleepy benches became our happiest memories 🥲', 'day_at_mdrs', 'morning', 495, 584),
    ('First Period Classic 🎙️', '"Yakavoolee tammya kodata kodatin node ond yet!" — 9 AM Maths fear was real, laughing after class hits harder today 💙', 'teachers', 'morning', 495, 584),
    ('Under-Desk Secret 😂', 'Quietly passing chakli & peanuts under the bench while Sir wrote on the board — nobody shared snacks like MDRS friends!', 'students_zone', 'morning', 495, 584),

    -- MORNING: 9:45 AM - 12:00 PM (585..720) -> Class Pranks & 11:00 AM 2-Minute Break
    ('11:00 AM Break Bell ⏰', 'That 11 o''clock break felt like 2 minutes long — one bell and back to benches, wish we could freeze one corridor laugh ✨', 'day_at_mdrs', 'morning', 585, 720),
    ('Hostel Phone Secret 📱', 'Madhu Anna thought we called parents... meanwhile the whole gang watched movies! Miss those fearless hostel days 😂❤️', 'iconic_moments', 'morning', 585, 720),
    ('Backbench Paper Jets 🚀', 'Hiding chalk inside the globe & flying 50m paper jets mid-class — those naughty laughs still keep us smiling today 💙', 'students_zone', 'morning', 585, 720),
    ('11:30 AM Bench Dreams 📸', 'Staring at the blackboard waiting for the lunch bell — now we''d sit on that wooden bench all day just to meet everyone 🥹', 'gallery', 'morning', 585, 720),

    -- AFTERNOON: 1:00 PM - 4:44 PM (780..1004) -> 1:00 PM Long Dining Bench & Sleepy Afternoon Periods
    ('1:00 PM Lunch Bench 🍛', '"Save a seat next to me!" at the long dining hall — food was simple, but sitting beside our gang made it five-star ❤️', 'day_at_mdrs', 'evening', 780, 1004),
    ('Sleepy 2 PM Class 😴', 'Fighting afternoon sleep after 1 PM lunch while dodging Raju Anna outside — those silly afternoons never come back 🥲', 'iconic_moments', 'evening', 780, 1004),
    ('Afternoon Bench Jokes 🌟', 'Passing folded notes & sketching on notebooks till 5 PM — open People to see how far your benchmates have come!', 'people', 'evening', 780, 1004),
    ('Afternoon Roll Call 👑', 'Remember nodding off right on the desk while toppers asked extra doubts? Tap Students Zone for batch legends 😂', 'students_zone', 'evening', 780, 1004),

    -- EVENING: 4:45 PM - 6:59 PM (1005..1139) -> 5:00 PM Freedom Bell, 5:30 Tea & Sunset Cricket Ground
    ('5:00 PM Freedom Bell 🎉', '5 PM bell rang and books slammed shut — hostel freedom started there, and my heart still waits for that sound 💙', 'day_at_mdrs', 'evening', 1005, 1139),
    ('5:30 PM Tea & Ground ⚡', 'Gulping evening tea in 30 seconds because the ground was waiting — life peaked when sunset meant one more over 🏏', 'day_at_mdrs', 'evening', 1005, 1139),
    ('Last Over Before Dark 🌅', '"Last ball, pakka!" under Shahapur''s orange sky — dusty shoes, loud appeals, and friendships that still shine bright ✨', 'day_at_mdrs', 'evening', 1005, 1139),
    ('Sunset Hostel Walk ✍️', 'Walking back covered in ground dust laughing over missed catches — check your friends'' farewell shirt notes tonight 🥹', 'farewell_shirt', 'evening', 1005, 1139),

    -- NIGHT: 7:00 PM - 9:00 PM (1140..1260) -> 7:30 PM Dinner Feast, 9 PM Study Hour Power-Cut Prayer & Hostel Nights
    ('7:30 PM Hostel Dinner 🍲', 'After running wild on the ground, 7:30 PM dinner tasted like a royal feast — missing those loud mess-hall jokes tonight ❤️', 'day_at_mdrs', 'evening', 1140, 1260),
    ('9 PM Power-Cut Prayer 🙏', 'Opening books for night study and praying for a power cut — one sudden darkness and the whole block cheered! 😂', 'day_at_mdrs', 'evening', 1140, 1260),
    ('Hostel Night Legends 🔥', 'Raju Anna outside, House Leader inside & "Akka for All" echoes — nobody laughs like our MDRS Dorigudda family 💙', 'iconic_moments', 'evening', 1140, 1260),
    ('After-Study Kitchen Raid 🌙', 'Sneaking puris, papad & mangoes after study hour — growing up is cool, but MDRS hostel nights hit different 🥹', 'students_zone', 'evening', 1140, 1260)
) as v(title, body, route, slot, min_minute_ist, max_minute_ist)
where not exists (
  select 1 from public.daily_notification_templates t where t.title = v.title
);

-- 3. Daily Random Timing Lock (ensures 1 random morning + 1 random afternoon/night push per IST day)
create table if not exists public.daily_push_schedule (
  push_date date not null,
  slot text not null check (slot in ('morning', 'evening')),
  target_minute_ist integer not null,
  sent boolean not null default false,
  template_id uuid references public.daily_notification_templates(id) on delete set null,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  primary key (push_date, slot)
);

alter table public.daily_push_schedule enable row level security;

drop policy if exists "daily_push_schedule_service_all" on public.daily_push_schedule;
create policy "daily_push_schedule_service_all"
  on public.daily_push_schedule
  for all
  to service_role
  using (true)
  with check (true);

-- 4. Send History Logs (visible to admin in Supabase Table Editor)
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

-- 5. Enable pg_cron + pg_net extensions (available on Supabase Free Tier)
create extension if not exists pg_cron;
create extension if not exists pg_net;

-- 6. Daily 2x Randomized Push Scheduler (runs every 15 mins -> Edge Function picks random morning <= 12 PM & afternoon/night 1 PM-9 PM IST)
-- After deploying `send-daily-notification` with secrets FIREBASE_SERVICE_ACCOUNT_JSON & CRON_SECRET,
-- replace YOUR_CRON_SECRET below and run this command once in Supabase SQL Editor:
--
-- select cron.schedule(
--   'mdrs_daily_random_push',
--   '0,15,30,45 * * * *',
--   $$
--   select net.http_post(
--     url := 'https://rzctidqkprksrzrxewvn.supabase.co/functions/v1/send-daily-notification',
--     headers := jsonb_build_object(
--       'Content-Type', 'application/json',
--       'x-cron-secret', 'YOUR_CRON_SECRET'
--     ),
--     body := '{}'::jsonb
--   );
--   $$
-- );
do $$
declare
  v_job_id bigint;
begin
  for v_job_id in
    select jobid from cron.job where jobname in ('mdrs_daily_11am_ist_push', 'mdrs_daily_random_push')
  loop
    perform cron.unschedule(v_job_id);
  end loop;
exception
  when undefined_table then null;
  when insufficient_privilege then null;
end $$;

notify pgrst, 'reload schema';
