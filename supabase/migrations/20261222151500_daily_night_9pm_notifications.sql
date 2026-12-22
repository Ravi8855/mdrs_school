-- Migration: 20261222151500_daily_night_9pm_notifications.sql
-- Description: Switch from 2x daily random pushes to 1x daily exact 9:00 PM IST (15:30 UTC) push.
--              Adds Option A 7-day rotation (35 unique bell-free templates), removes duplicate
--              active templates, allows slot 'night', and updates pg_cron schedule instructions.

-- 1. Allow 'night' slot in daily_push_schedule (preserving historical 'morning'/'evening' rows)
alter table public.daily_push_schedule
  drop constraint if exists daily_push_schedule_slot_check;

alter table public.daily_push_schedule
  add constraint daily_push_schedule_slot_check
  check (slot in ('morning', 'evening', 'night'));

-- 2. Add Option A rotation metadata columns to daily_notification_templates
alter table public.daily_notification_templates
  add column if not exists day_of_week integer check (day_of_week between 0 and 6);

alter table public.daily_notification_templates
  add column if not exists theme text;

-- 3. Deactivate all previous morning/evening templates (keeps log foreign keys intact)
update public.daily_notification_templates
set is_active = false
where slot in ('morning', 'evening') or slot is null;

-- Also deactivate any existing template that mentions a night/study/dinner/evening bell
update public.daily_notification_templates
set is_active = false
where title ~* '\m(night|study|dinner|evening|hostel|sleep|9\s*:?\s*0{0,2}\s*pm|10\s*:?\s*30\s*pm)\s*bell\M'
   or body ~* '\m(night|study|dinner|evening|hostel|sleep|9\s*:?\s*0{0,2}\s*pm|10\s*:?\s*30\s*pm)\s*bell\M';

-- 4. Seed 35 brand-new unique Option A templates (5 per weekday, ZERO bell wording, valid app routes)
--    day_of_week: 0=Sun, 1=Mon, 2=Tue, 3=Wed, 4=Thu, 5=Fri, 6=Sat
--    min_minute_ist/max_minute_ist = 1260..1269 (9:00 PM - 9:09 PM IST)
with seeds(title, body, route, day_of_week, theme) as (
  values
    -- MONDAY (1): Funny Study Hour & Classroom Pranks
    ('9 PM Study Hour 📚', 'Books open, eyes half-closed… everyone secretly praying for a power cut right now 😂', 'day_at_mdrs', 1, 'study'),
    ('Power-Cut Celebration ⚡', 'One second of darkness at 9 PM and the whole MDRS block cheered louder than a stadium!', 'day_at_mdrs', 1, 'study'),
    ('Silent Study Illusion 🤫', 'Pretending to read seriously the second footsteps passed outside the study hall door 😂', 'students_zone', 1, 'study'),
    ('Backbench Revision 🎒', 'Reading one chapter in an hour, laughing for 59 minutes about morning class.', 'students_zone', 1, 'study'),
    ('Under-Desk Secret 😂', 'Passing chakli and peanuts under the bench while Sir faced the board — elite teamwork!', 'iconic_moments', 1, 'study'),

    -- TUESDAY (2): Hostel Nights & House Leader
    ('House Leader Check 🚨', '10:30 PM was official lights-out… whether we actually slept depended on your House Leader!', 'day_at_mdrs', 2, 'hostel'),
    ('Midnight Blanket Gang 🌙', 'Official sleep time started at 10:30 — official hostel gossip time started right after 😂', 'day_at_mdrs', 2, 'hostel'),
    ('Hostel Phone Legends 📱', 'Madhu Anna thought we called parents… meanwhile the whole gang watched movies together! 😂', 'iconic_moments', 2, 'hostel'),
    ('6 AM Promise 😅', 'Going to sleep promising "6 AM sharp tomorrow"… knowing very well we''d wake up at 8!', 'day_at_mdrs', 2, 'hostel'),
    ('Dorm Story Time 🗣️', 'One whisper after lights-out turned into the whole room crying laughing till midnight.', 'iconic_moments', 2, 'hostel'),

    -- WEDNESDAY (3): Hostel Houses & Batch Gang
    ('Which House Ruled? 🏡', 'Krishna, Bhima, Sindhu, Godhawari, Kaveri, Yamuna, Ganga — drop your best dorm memory tonight!', 'iconic_moments', 3, 'houses'),
    ('Raju Anna Alert 😂', 'Raju Anna outside, House Leader inside, and "Akka for All" echoes — pure MDRS Dorigudda!', 'iconic_moments', 3, 'houses'),
    ('Save My Seat! 💛', 'Who was the one friend who always saved a bench or dining seat just for you?', 'students_zone', 3, 'houses'),
    ('Batch Check-In 👋', 'From 2013 to 2017 — every MDRS batch wrote its own legend inside those hostel walls ✨', 'students_zone', 3, 'houses'),
    ('Who Was the Real Legend? 🏆', 'Night check-in: cast your vote for the batch legends before the leaderboard shifts!', 'voting', 3, 'houses'),

    -- THURSDAY (4): Food, Chai & Mess Hall
    ('Hostel Dinner Craving 🍲', 'Simple food, steel plates, and loud jokes with friends — nothing tasted better after evening play ❤️', 'day_at_mdrs', 4, 'food'),
    ('After-Study Kitchen Raid 🌙', 'Sneaking puris, papad & mangoes after study hour — hostel nights really hit different 🥹', 'students_zone', 4, 'food'),
    ('Chai & Khari Flashback ☕', 'Randomly missing that 8 AM dipped khari before tomorrow even starts… only hostellers get it!', 'day_at_mdrs', 4, 'food'),
    ('Long Dining Bench 🍛', 'Food was simple, but sitting beside our gang at the dining hall made every meal five-star ❤️', 'day_at_mdrs', 4, 'food'),
    ('Morning Tiffin Sprint 🍽️', 'Finishing hot tiffin in 15 minutes flat before 9 AM class — noisy plates, full hearts!', 'day_at_mdrs', 4, 'food'),

    -- FRIDAY (5): Sports & Shahapur Sunset
    ('One Last Over 🏏', 'Dusty shoes, loud appeals, and Shahapur''s orange sky before heading back to the hostel ✨', 'day_at_mdrs', 5, 'sports'),
    ('Evening Ground Legends ⚡', 'Gulping 5:30 PM tea in 30 seconds because cricket, kabaddi & volleyball were waiting!', 'day_at_mdrs', 5, 'sports'),
    ('Sunset Walk Back 🌅', 'Walking to the hostel covered in ground dust, arguing over that one missed catch 😂', 'gallery', 5, 'sports'),
    ('5 PM Freedom Feeling 🎉', 'Textbooks slammed shut, bags tossed on beds — pure hostel freedom started every evening!', 'day_at_mdrs', 5, 'sports'),
    ('Champion Throwback 🏆', 'Remember cheering till your voice broke during campus matches? Relive the memories tonight!', 'celebrations', 5, 'sports'),

    -- SATURDAY (6): Teachers, Dialogues & Laughs
    ('Classic Classroom Line 🎙️', 'One famous teacher dialogue in the dorm was enough to make the whole room cry laughing 😂', 'teachers', 6, 'teachers'),
    ('9 AM Maths Flashback 📐', '"Yakavoolee tammya kodata kodatin node ond yet!" — fear back then, pure laughter today 💙', 'teachers', 6, 'teachers'),
    ('Teachers Who Shaped Us 🙏', 'Behind every strict look was someone quietly building our future. Visit Teacher Zone tonight.', 'teacher_zone', 6, 'teachers'),
    ('Chalk & Paper Jets 🚀', 'Hiding chalk inside the globe & launching 50m paper jets — our naughty streak was unmatched!', 'iconic_moments', 6, 'teachers'),
    ('Singing & Arts Magic 🎶', 'From assembly tunes to annual day rehearsals — those campus voices still echo in our hearts ✨', 'celebrations', 6, 'teachers'),

    -- SUNDAY (0): Emotional, Throwbacks & Interactive
    ('Different Cities, Same Roof 🌙', 'We used to end every day in the same hostel… hope you''re smiling tonight, batchmate 💙', 'gallery', 0, 'emotional'),
    ('One More Night at MDRS 🥹', 'If you could relive just one 9 PM study hour with the whole gang, who would sit beside you?', 'day_at_mdrs', 0, 'emotional'),
    ('Read Your Shirt Notes ✍️', 'Someone wrote a memory you''ll treasure forever — check the Farewell Shirt wall tonight!', 'farewell_shirt', 0, 'emotional'),
    ('Night Gallery Throwback 📸', 'Take 1 minute before sleep to look back at the faces that made school unforgettable 💛', 'gallery', 0, 'emotional'),
    ('Drop Your Funniest Memory 📝', 'What''s the craziest thing that happened after 9 PM in your dorm? Share it in Iconic Moments!', 'iconic_moments', 0, 'emotional')
)
update public.daily_notification_templates t
set
  body = s.body,
  route = s.route,
  slot = 'night',
  min_minute_ist = 1260,
  max_minute_ist = 1269,
  day_of_week = s.day_of_week,
  theme = s.theme,
  is_active = true
from seeds s
where lower(trim(t.title)) = lower(trim(s.title));

with seeds(title, body, route, day_of_week, theme) as (
  values
    ('9 PM Study Hour 📚', 'Books open, eyes half-closed… everyone secretly praying for a power cut right now 😂', 'day_at_mdrs', 1, 'study'),
    ('Power-Cut Celebration ⚡', 'One second of darkness at 9 PM and the whole MDRS block cheered louder than a stadium!', 'day_at_mdrs', 1, 'study'),
    ('Silent Study Illusion 🤫', 'Pretending to read seriously the second footsteps passed outside the study hall door 😂', 'students_zone', 1, 'study'),
    ('Backbench Revision 🎒', 'Reading one chapter in an hour, laughing for 59 minutes about morning class.', 'students_zone', 1, 'study'),
    ('Under-Desk Secret 😂', 'Passing chakli and peanuts under the bench while Sir faced the board — elite teamwork!', 'iconic_moments', 1, 'study'),

    ('House Leader Check 🚨', '10:30 PM was official lights-out… whether we actually slept depended on your House Leader!', 'day_at_mdrs', 2, 'hostel'),
    ('Midnight Blanket Gang 🌙', 'Official sleep time started at 10:30 — official hostel gossip time started right after 😂', 'day_at_mdrs', 2, 'hostel'),
    ('Hostel Phone Legends 📱', 'Madhu Anna thought we called parents… meanwhile the whole gang watched movies together! 😂', 'iconic_moments', 2, 'hostel'),
    ('6 AM Promise 😅', 'Going to sleep promising "6 AM sharp tomorrow"… knowing very well we''d wake up at 8!', 'day_at_mdrs', 2, 'hostel'),
    ('Dorm Story Time 🗣️', 'One whisper after lights-out turned into the whole room crying laughing till midnight.', 'iconic_moments', 2, 'hostel'),

    ('Which House Ruled? 🏡', 'Krishna, Bhima, Sindhu, Godhawari, Kaveri, Yamuna, Ganga — drop your best dorm memory tonight!', 'iconic_moments', 3, 'houses'),
    ('Raju Anna Alert 😂', 'Raju Anna outside, House Leader inside, and "Akka for All" echoes — pure MDRS Dorigudda!', 'iconic_moments', 3, 'houses'),
    ('Save My Seat! 💛', 'Who was the one friend who always saved a bench or dining seat just for you?', 'students_zone', 3, 'houses'),
    ('Batch Check-In 👋', 'From 2013 to 2017 — every MDRS batch wrote its own legend inside those hostel walls ✨', 'students_zone', 3, 'houses'),
    ('Who Was the Real Legend? 🏆', 'Night check-in: cast your vote for the batch legends before the leaderboard shifts!', 'voting', 3, 'houses'),

    ('Hostel Dinner Craving 🍲', 'Simple food, steel plates, and loud jokes with friends — nothing tasted better after evening play ❤️', 'day_at_mdrs', 4, 'food'),
    ('After-Study Kitchen Raid 🌙', 'Sneaking puris, papad & mangoes after study hour — hostel nights really hit different 🥹', 'students_zone', 4, 'food'),
    ('Chai & Khari Flashback ☕', 'Randomly missing that 8 AM dipped khari before tomorrow even starts… only hostellers get it!', 'day_at_mdrs', 4, 'food'),
    ('Long Dining Bench 🍛', 'Food was simple, but sitting beside our gang at the dining hall made every meal five-star ❤️', 'day_at_mdrs', 4, 'food'),
    ('Morning Tiffin Sprint 🍽️', 'Finishing hot tiffin in 15 minutes flat before 9 AM class — noisy plates, full hearts!', 'day_at_mdrs', 4, 'food'),

    ('One Last Over 🏏', 'Dusty shoes, loud appeals, and Shahapur''s orange sky before heading back to the hostel ✨', 'day_at_mdrs', 5, 'sports'),
    ('Evening Ground Legends ⚡', 'Gulping 5:30 PM tea in 30 seconds because cricket, kabaddi & volleyball were waiting!', 'day_at_mdrs', 5, 'sports'),
    ('Sunset Walk Back 🌅', 'Walking to the hostel covered in ground dust, arguing over that one missed catch 😂', 'gallery', 5, 'sports'),
    ('5 PM Freedom Feeling 🎉', 'Textbooks slammed shut, bags tossed on beds — pure hostel freedom started every evening!', 'day_at_mdrs', 5, 'sports'),
    ('Champion Throwback 🏆', 'Remember cheering till your voice broke during campus matches? Relive the memories tonight!', 'celebrations', 5, 'sports'),

    ('Classic Classroom Line 🎙️', 'One famous teacher dialogue in the dorm was enough to make the whole room cry laughing 😂', 'teachers', 6, 'teachers'),
    ('9 AM Maths Flashback 📐', '"Yakavoolee tammya kodata kodatin node ond yet!" — fear back then, pure laughter today 💙', 'teachers', 6, 'teachers'),
    ('Teachers Who Shaped Us 🙏', 'Behind every strict look was someone quietly building our future. Visit Teacher Zone tonight.', 'teacher_zone', 6, 'teachers'),
    ('Chalk & Paper Jets 🚀', 'Hiding chalk inside the globe & launching 50m paper jets — our naughty streak was unmatched!', 'iconic_moments', 6, 'teachers'),
    ('Singing & Arts Magic 🎶', 'From assembly tunes to annual day rehearsals — those campus voices still echo in our hearts ✨', 'celebrations', 6, 'teachers'),

    ('Different Cities, Same Roof 🌙', 'We used to end every day in the same hostel… hope you''re smiling tonight, batchmate 💙', 'gallery', 0, 'emotional'),
    ('One More Night at MDRS 🥹', 'If you could relive just one 9 PM study hour with the whole gang, who would sit beside you?', 'day_at_mdrs', 0, 'emotional'),
    ('Read Your Shirt Notes ✍️', 'Someone wrote a memory you''ll treasure forever — check the Farewell Shirt wall tonight!', 'farewell_shirt', 0, 'emotional'),
    ('Night Gallery Throwback 📸', 'Take 1 minute before sleep to look back at the faces that made school unforgettable 💛', 'gallery', 0, 'emotional'),
    ('Drop Your Funniest Memory 📝', 'What''s the craziest thing that happened after 9 PM in your dorm? Share it in Iconic Moments!', 'iconic_moments', 0, 'emotional')
)
insert into public.daily_notification_templates (title, body, route, slot, min_minute_ist, max_minute_ist, day_of_week, theme, is_active)
select s.title, s.body, s.route, 'night', 1260, 1269, s.day_of_week, s.theme, true
from seeds s
where not exists (
  select 1 from public.daily_notification_templates t
  where lower(trim(t.title)) = lower(trim(s.title))
     or lower(trim(t.body)) = lower(trim(s.body))
);

-- 5. Safety dedup before creating unique indexes (keeps oldest row active if duplicates existed)
with dup_titles as (
  select id, row_number() over (partition by lower(trim(title)) order by created_at asc, id asc) as rn
  from public.daily_notification_templates
  where is_active = true and slot = 'night'
),
dup_bodies as (
  select id, row_number() over (partition by lower(trim(body)) order by created_at asc, id asc) as rn
  from public.daily_notification_templates
  where is_active = true and slot = 'night'
)
update public.daily_notification_templates
set is_active = false
where id in (
  select id from dup_titles where rn > 1
  union
  select id from dup_bodies where rn > 1
);

-- Prevent future duplicate active night titles or bodies
create unique index if not exists daily_notif_active_night_title_uniq
  on public.daily_notification_templates (lower(trim(title)))
  where is_active = true and slot = 'night';

create unique index if not exists daily_notif_active_night_body_uniq
  on public.daily_notification_templates (lower(trim(body)))
  where is_active = true and slot = 'night';

-- 6. Remove old twice-daily / morning cron jobs so only 9:00 PM IST runs
do $$
declare
  v_job_id bigint;
begin
  for v_job_id in
    select jobid from cron.job
    where jobname in ('mdrs_daily_11am_ist_push', 'mdrs_daily_random_push', 'mdrs_daily_night_9pm_push')
  loop
    perform cron.unschedule(v_job_id);
  end loop;
exception
  when undefined_table then null;
  when insufficient_privilege then null;
end $$;

-- 7. Schedule EXACTLY 9:00 PM IST daily (15:30 UTC = 21:00 IST)
--    Run this once in Supabase SQL Editor after replacing YOUR_CRON_SECRET:
--
-- select cron.schedule(
--   'mdrs_daily_night_9pm_push',
--   '30 15 * * *',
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

notify pgrst, 'reload schema';
