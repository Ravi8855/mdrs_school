# MDRS Push Notifications Guide (Option B)

Firebase Cloud Messaging + Supabase Edge Functions + Android high-priority heads-up delivery.

## 1. Firebase Configuration
- Project ID: `mdrs-school`
- Android Application ID: `com.mdrs.school.mdrs_mobile_app`
- Config File: `android/app/google-services.json`
- Core Library Desugaring: `desugar_jdk_libs:2.1.4` enabled in Gradle.

## 2. Android Notification Channel
- Channel ID: `mdrs_daily_memories_v1` (`Importance.max`)
- Primary Rich Topic: `mdrs_daily_rich_v2` (high-priority data-only)
- Legacy Topic: `mdrs_daily_all` (auto-unsubscribed after upgrading to rich v2)
- Branding: Circular pink MDRS app logo `largeIcon`, `subText: 'MDRS'`, and bold `M` status icon.

## 3. Supabase Database Tables
- `device_push_tokens`: stores FCM device tokens per school.
- `daily_notification_templates`: 23 time-matched funny & emotional one-line messages.
- `daily_push_schedule`: locks one random IST minute per morning and evening slot daily.
- `notification_send_logs`: records sent notifications and FCM HTTP v1 responses.

## 4. Twice-Daily Randomized IST Schedule
- Morning slot: random daily minute between 7:00 AM and 11:45 AM IST (within 12:00 PM).
- Afternoon/Night slot: random daily minute between 1:00 PM and 8:45 PM IST (within 9:00 PM).
- Scheduler: `pg_cron` job `mdrs_daily_random_push` running on `0,15,30,45 * * * *`.
- Secrets: `FIREBASE_SERVICE_ACCOUNT_JSON` and `CRON_SECRET`; supports `{ "force": true }` test sends.
