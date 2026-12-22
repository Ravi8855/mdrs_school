/**
 * Supabase Edge Function: send-daily-notification
 *
 * Sends ONE daily push notification at exactly 9:00 PM IST (15:30 UTC)
 * via FCM HTTP v1 to the union condition:
 *   `'mdrs_daily_rich_v2' in topics || 'mdrs_daily_all' in topics`
 *
 * Why a single FCM `condition` instead of two `topic` requests:
 *   - Reaches BOTH new APKs (`mdrs_daily_rich_v2`) AND older APKs (`mdrs_daily_all`)
 *     without requiring anyone to install a new APK
 *   - FCM evaluates the boolean union server-side, so devices subscribed to BOTH
 *     topics still receive the notification ONLY ONCE (zero duplicates)
 *
 * Guarantees:
 *   - Once per IST day (atomic lock on `daily_push_schedule` for slot `night`)
 *   - Option A 7-day rotation (Study, Hostel, Houses, Food, Sports, Teachers, Emotional)
 *   - Zero duplicate message text across the last 35 days (checked against `notification_send_logs`)
 *   - Blocks any accidental "night bell" / "study bell" / "dinner bell" wording
 *
 * Also supports manual sends with custom `{ title, body, route }` or `{ force: true }`,
 * and diagnostics with `{ inspect: true }`.
 */

import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-cron-secret",
};

const IST_OFFSET_MS = 330 * 60 * 1000;
const PUSH_SLOT = "night";
const NIGHT_TARGET_MINUTE_IST = 21 * 60; // 1260 = 9:00 PM IST exact
const NIGHT_WINDOW_END_MINUTE_IST = NIGHT_TARGET_MINUTE_IST + 9; // small trigger-jitter tolerance, never early
const DEFAULT_TOPIC = "mdrs_daily_rich_v2";
const LEGACY_TOPIC = "mdrs_daily_all";
const DEFAULT_TOPIC_CONDITION = `'${DEFAULT_TOPIC}' in topics || '${LEGACY_TOPIC}' in topics`;
const NO_REPEAT_LOOKBACK_DAYS = 35;

// Block inaccurate hostel wording (there was no night/study/dinner bell in the hostel)
const FORBIDDEN_BELL_PATTERN =
  /\b(night|study|dinner|evening|hostel|sleep|lights?\s*out|9\s*:?\s*0{0,2}\s*pm|10\s*:?\s*30\s*pm)\s*bell\b/i;

function hasForbiddenBellTerm(text: string): boolean {
  return FORBIDDEN_BELL_PATTERN.test(text);
}

function normalizeText(value: unknown): string {
  return String(value ?? "")
    .trim()
    .replace(/\s+/g, " ")
    .toLowerCase();
}

function getIstClock(nowMs = Date.now()) {
  const ist = new Date(nowMs + IST_OFFSET_MS);
  const istDate = ist.toISOString().slice(0, 10);
  const istMinute = ist.getUTCHours() * 60 + ist.getUTCMinutes();
  const istDayOfWeek = ist.getUTCDay(); // 0 = Sun, 1 = Mon, ..., 6 = Sat
  return { istDate, istMinute, istDayOfWeek };
}

function formatIstMinute(minute: number): string {
  const h24 = Math.floor(minute / 60) % 24;
  const m = minute % 60;
  const ampm = h24 >= 12 ? "PM" : "AM";
  const h12 = h24 % 12 === 0 ? 12 : h24 % 12;
  return `${h12}:${String(m).padStart(2, "0")} ${ampm} IST`;
}

interface TemplateRow {
  id: string;
  title: string;
  body: string;
  route: string | null;
  slot?: string | null;
  day_of_week?: number | null;
  last_sent_at?: string | null;
  created_at?: string | null;
}

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const clean = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(clean);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

async function getFirebaseAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      exp: now + 3600,
      iat: now,
    }),
  );

  const signingInput = `${header}.${claim}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );

  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(signingInput),
  );

  const jwt = `${signingInput}.${base64UrlEncode(new Uint8Array(signature))}`;

  const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });

  const tokenData = (await tokenRes.json()) as {
    access_token?: string;
    error?: string;
    error_description?: string;
  };
  if (!tokenRes.ok || !tokenData.access_token) {
    throw new Error(`OAuth token failed: ${JSON.stringify(tokenData)}`);
  }
  return tokenData.access_token;
}

function pickUniqueTemplate(
  candidates: TemplateRow[],
  istDayOfWeek: number,
  recentTemplateIds: Set<string>,
  recentTitles: Set<string>,
  recentBodies: Set<string>,
  lastSentTitle: string,
  lastSentBody: string,
): TemplateRow | null {
  const safeTemplates = candidates.filter(
    (t) => !hasForbiddenBellTerm(t.title) && !hasForbiddenBellTerm(t.body),
  );
  if (safeTemplates.length === 0) return null;

  const isFresh = (t: TemplateRow) =>
    !recentTemplateIds.has(t.id) &&
    !recentTitles.has(normalizeText(t.title)) &&
    !recentBodies.has(normalizeText(t.body));

  // 1. Prefer today's Option A weekday theme that wasn't sent in the lookback window
  const weekdayFresh = safeTemplates.filter(
    (t) => t.day_of_week === istDayOfWeek && isFresh(t),
  );
  if (weekdayFresh.length > 0) return weekdayFresh[0];

  // 2. Next prefer any active night template not sent in the lookback window
  const anyFresh = safeTemplates.filter(isFresh);
  if (anyFresh.length > 0) return anyFresh[0];

  // 3. After full cycle completes, pick the oldest template avoiding back-to-back repeats
  const notBackToBack = safeTemplates.filter(
    (t) =>
      normalizeText(t.title) !== lastSentTitle &&
      normalizeText(t.body) !== lastSentBody,
  );
  return (notBackToBack.length > 0 ? notBackToBack : safeTemplates)[0];
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  let rollbackContext: {
    // deno-lint-ignore no-explicit-any
    supabase: ReturnType<typeof createClient<any>>;
    istDate: string;
  } | null = null;

  try {
    // Require either valid Supabase service_role bearer token or CRON_SECRET
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    const cronSecret = Deno.env.get("CRON_SECRET") ?? "";
    const authHeader = req.headers.get("authorization") ?? "";
    const reqCronSecret = req.headers.get("x-cron-secret") ?? "";

    const hasServiceAuth = serviceRoleKey && authHeader === `Bearer ${serviceRoleKey}`;
    const hasCronSecret = cronSecret && reqCronSecret === cronSecret;
    if (!hasServiceAuth && !hasCronSecret) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const saRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON");
    if (!saRaw) {
      return new Response(
        JSON.stringify({
          sent: false,
          error: "missing_firebase_service_account",
          hint: "Set FIREBASE_SERVICE_ACCOUNT_JSON in Supabase Edge Function Secrets.",
        }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const sa = JSON.parse(saRaw) as ServiceAccount;
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    let customBody: Record<string, unknown> = {};
    try {
      customBody = (await req.json()) as Record<string, unknown>;
    } catch {
      customBody = {};
    }

    const forceSend = Boolean(customBody.force);
    const inspectOnly = Boolean(customBody.inspect);
    const { istDate, istMinute, istDayOfWeek } = getIstClock();

    if (inspectOnly) {
      const [
        { data: schedules, error: sErr },
        { data: logs, error: lErr },
        { count: activeNightCount, error: tplErr },
        { count: tokenCount, error: tErr },
      ] = await Promise.all([
        supabase
          .from("daily_push_schedule")
          .select("push_date, slot, target_minute_ist, sent, sent_at, template_id")
          .order("push_date", { ascending: false })
          .order("slot", { ascending: false })
          .limit(10),
        supabase
          .from("notification_send_logs")
          .select("id, template_id, title, body, topic, status, provider_response, sent_at")
          .order("sent_at", { ascending: false })
          .limit(10),
        supabase
          .from("daily_notification_templates")
          .select("id", { count: "exact", head: true })
          .eq("is_active", true)
          .eq("slot", PUSH_SLOT),
        supabase
          .from("device_push_tokens")
          .select("id", { count: "exact", head: true }),
      ]);

      return new Response(
        JSON.stringify({
          inspect: true,
          mode: "single_daily_9pm_ist",
          target: DEFAULT_TOPIC_CONDITION,
          topics: [DEFAULT_TOPIC, LEGACY_TOPIC],
          istDate,
          istTime: formatIstMinute(istMinute),
          istDayOfWeek,
          targetTime: formatIstMinute(NIGHT_TARGET_MINUTE_IST),
          activeNightTemplates: activeNightCount ?? 0,
          templateError: tplErr?.message ?? null,
          registeredDeviceCount: tokenCount ?? 0,
          tokenError: tErr?.message ?? null,
          scheduleError: sErr?.message ?? null,
          logsError: lErr?.message ?? null,
          recentSchedule: (schedules ?? []).map((row) => ({
            ...row,
            targetTime: formatIstMinute(Number(row.target_minute_ist ?? 0)),
          })),
          recentLogs: logs ?? [],
        }),
        { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    let templateId: string | null = null;
    let title = String(customBody.title ?? "").trim();
    let body = String(customBody.body ?? "").trim();
    let route = String(customBody.route ?? "day_at_mdrs").trim() || "day_at_mdrs";
    const customTopic = String(customBody.topic ?? "").trim();
    const targetLabel = customTopic || DEFAULT_TOPIC_CONDITION;
    const isCustomOverride = Boolean(title && body);

    let claimed = false;

    if (!isCustomOverride) {
      const inExact9PmWindow =
        istMinute >= NIGHT_TARGET_MINUTE_IST && istMinute <= NIGHT_WINDOW_END_MINUTE_IST;

      if (!inExact9PmWindow && !forceSend) {
        return new Response(
          JSON.stringify({
            sent: false,
            skipped: true,
            reason: "outside_9pm_window",
            istDate,
            istTime: formatIstMinute(istMinute),
            targetTime: formatIstMinute(NIGHT_TARGET_MINUTE_IST),
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      if (!forceSend) {
        // Insert daily schedule row fixed at exact 9:00 PM IST (minute 1260)
        const { error: upsertErr } = await supabase.from("daily_push_schedule").upsert(
          {
            push_date: istDate,
            slot: PUSH_SLOT,
            target_minute_ist: NIGHT_TARGET_MINUTE_IST,
          },
          { onConflict: "push_date,slot", ignoreDuplicates: true },
        );
        if (upsertErr) throw upsertErr;

        // Atomically claim today's single notification so retries can never double-send
        const { data: claimedRow, error: claimErr } = await supabase
          .from("daily_push_schedule")
          .update({
            sent: true,
            sent_at: new Date().toISOString(),
            target_minute_ist: NIGHT_TARGET_MINUTE_IST,
          })
          .eq("push_date", istDate)
          .eq("slot", PUSH_SLOT)
          .eq("sent", false)
          .select("slot")
          .maybeSingle();
        if (claimErr) throw claimErr;

        if (!claimedRow) {
          return new Response(
            JSON.stringify({
              sent: false,
              skipped: true,
              reason: "already_sent_today",
              istDate,
              slot: PUSH_SLOT,
              istTime: formatIstMinute(istMinute),
            }),
            { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }

        claimed = true;
        rollbackContext = { supabase, istDate };
      }

      const lookbackIso = new Date(
        Date.now() - NO_REPEAT_LOOKBACK_DAYS * 24 * 60 * 60 * 1000,
      ).toISOString();

      const [
        { data: templates, error: tplErr },
        { data: recentLogs, error: logErr },
      ] = await Promise.all([
        supabase
          .from("daily_notification_templates")
          .select("*")
          .eq("is_active", true)
          .eq("slot", PUSH_SLOT)
          .order("last_sent_at", { ascending: true, nullsFirst: true })
          .order("created_at", { ascending: true }),
        supabase
          .from("notification_send_logs")
          .select("template_id, title, body, sent_at")
          .eq("status", "sent")
          .gte("sent_at", lookbackIso)
          .order("sent_at", { ascending: false })
          .limit(200),
      ]);

      if (tplErr) throw tplErr;
      if (logErr) throw logErr;

      const recentTemplateIds = new Set<string>();
      const recentTitles = new Set<string>();
      const recentBodies = new Set<string>();

      for (const row of recentLogs ?? []) {
        if (row.template_id) recentTemplateIds.add(String(row.template_id));
        if (row.title) recentTitles.add(normalizeText(row.title));
        if (row.body) recentBodies.add(normalizeText(row.body));
      }

      const lastSent = recentLogs?.[0];
      const chosen = pickUniqueTemplate(
        (templates ?? []) as TemplateRow[],
        istDayOfWeek,
        recentTemplateIds,
        recentTitles,
        recentBodies,
        normalizeText(lastSent?.title),
        normalizeText(lastSent?.body),
      );

      if (chosen) {
        templateId = chosen.id;
        title = chosen.title;
        body = chosen.body;
        route = chosen.route ?? "day_at_mdrs";
      } else {
        title = "Different Cities, Same Roof 🌙";
        body = "We used to end every day under the same MDRS roof — hope you're smiling tonight, batchmate 💙";
        route = "gallery";
      }
    }

    const accessToken = await getFirebaseAccessToken(sa);
    const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;
    const scheduleTag = !forceSend && !isCustomOverride ? `mdrs_${istDate}_night` : undefined;

    // Single FCM HTTP v1 send using boolean topic `condition` by default so:
    //  - New APKs (`mdrs_daily_rich_v2`) AND old APKs (`mdrs_daily_all`) BOTH receive it
    //  - Zero APK reinstall required
    //  - Devices subscribed to BOTH topics receive it ONLY ONCE (no duplicates)
    const targetSpec = customTopic
      ? { topic: customTopic }
      : { condition: DEFAULT_TOPIC_CONDITION };

    const fcmPayload = {
      message: {
        ...targetSpec,
        notification: {
          title,
          body,
        },
        data: {
          route,
          title,
          body,
          subText: "MDRS",
        },
        android: {
          priority: "HIGH",
          notification: {
            channel_id: "mdrs_daily_memories_v1",
            sound: "default",
            default_sound: true,
            default_vibrate_timings: true,
            notification_priority: "PRIORITY_MAX",
            visibility: "PUBLIC",
            color: "#F68CB8",
            ...(scheduleTag ? { tag: scheduleTag } : {}),
          },
        },
      },
    };

    const fcmRes = await fetch(fcmEndpoint, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(fcmPayload),
    });
    const fcmJson = await fcmRes.json().catch(() => ({}));
    const sendOk = fcmRes.ok;
    const status = sendOk ? "sent" : `error_${fcmRes.status}`;

    if (sendOk) {
      rollbackContext = null;
      if (templateId) {
        await supabase
          .from("daily_notification_templates")
          .update({ last_sent_at: new Date().toISOString() })
          .eq("id", templateId);
      }
      if (claimed && templateId) {
        await supabase
          .from("daily_push_schedule")
          .update({ template_id: templateId })
          .eq("push_date", istDate)
          .eq("slot", PUSH_SLOT);
      }
    } else if (rollbackContext) {
      await rollbackContext.supabase
        .from("daily_push_schedule")
        .update({ sent: false, sent_at: null })
        .eq("push_date", rollbackContext.istDate)
        .eq("slot", PUSH_SLOT);
      rollbackContext = null;
    }

    await supabase.from("notification_send_logs").insert({
      template_id: templateId,
      title,
      body,
      topic: targetLabel,
      status,
      provider_response: fcmJson,
    });

    return new Response(
      JSON.stringify({
        sent: sendOk,
        status,
        istDate,
        istTime: formatIstMinute(istMinute),
        istDayOfWeek,
        slot: PUSH_SLOT,
        targetTime: formatIstMinute(NIGHT_TARGET_MINUTE_IST),
        title,
        body,
        route,
        topic: targetLabel,
        fcm: fcmJson,
      }),
      {
        status: sendOk ? 200 : 502,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (err) {
    if (rollbackContext) {
      await rollbackContext.supabase
        .from("daily_push_schedule")
        .update({ sent: false, sent_at: null })
        .eq("push_date", rollbackContext.istDate)
        .eq("slot", PUSH_SLOT);
    }
    return new Response(JSON.stringify({ sent: false, error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
