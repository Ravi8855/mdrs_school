/**
 * Supabase Edge Function: send-daily-notification
 *
 * Sends 2 randomized daily funny + emotional one-line push notifications
 * synced to "A Day at MDRS" timings via FCM HTTP v1 to topic `mdrs_daily_all`:
 *   - Morning slot: random daily time between 7:00 AM and 11:45 AM IST (within 12 PM)
 *   - Evening slot: random daily time between 1:00 PM and 8:45 PM IST (within 9 PM)
 *
 * Also supports manual sends with custom `{ title, body, route }` or `{ force: true }`.
 */

import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-cron-secret",
};

const IST_OFFSET_MS = 330 * 60 * 1000;

type PushSlot = "morning" | "evening";

interface SlotWindow {
  slot: PushSlot;
  windowStart: number; // inclusive minute in IST (0..1439)
  windowEnd: number;   // inclusive minute in IST
  pickMin: number;     // earliest randomized target minute
  pickMax: number;     // latest randomized target minute (ensures <= windowEnd on 15-min cron)
}

const SLOT_WINDOWS: SlotWindow[] = [
  { slot: "morning", windowStart: 420, windowEnd: 720, pickMin: 420, pickMax: 705 },
  { slot: "evening", windowStart: 780, windowEnd: 1260, pickMin: 780, pickMax: 1245 },
];

function getIstClock(nowMs = Date.now()) {
  const ist = new Date(nowMs + IST_OFFSET_MS);
  const istDate = ist.toISOString().slice(0, 10);
  const istMinute = ist.getUTCHours() * 60 + ist.getUTCMinutes();
  return { istDate, istMinute };
}

function randomIntInclusive(min: number, max: number): number {
  return min + Math.floor(Math.random() * (max - min + 1));
}

function formatIstMinute(minute: number): string {
  const h24 = Math.floor(minute / 60) % 24;
  const m = minute % 60;
  const ampm = h24 >= 12 ? "PM" : "AM";
  const h12 = h24 % 12 === 0 ? 12 : h24 % 12;
  return `${h12}:${String(m).padStart(2, "0")} ${ampm} IST`;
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

  const tokenData = (await tokenRes.json()) as { access_token?: string; error?: string; error_description?: string };
  if (!tokenRes.ok || !tokenData.access_token) {
    throw new Error(`OAuth token failed: ${JSON.stringify(tokenData)}`);
  }
  return tokenData.access_token;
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
    supabase: ReturnType<typeof createClient>;
    istDate: string;
    slot: PushSlot;
  } | null = null;

  try {
    // Require either valid Supabase service_role bearer token or optional CRON_SECRET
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
    const requestedSlot = customBody.slot === "morning" || customBody.slot === "evening"
      ? (customBody.slot as PushSlot)
      : null;

    const { istDate, istMinute } = getIstClock();
    const activeWindow = SLOT_WINDOWS.find(
      (w) => istMinute >= w.windowStart && istMinute <= w.windowEnd,
    );

    let templateId: string | null = null;
    let title = String(customBody.title ?? "").trim();
    let body = String(customBody.body ?? "").trim();
    let route = String(customBody.route ?? "day_at_mdrs").trim() || "day_at_mdrs";
    const customTopic = String(customBody.topic ?? "").trim();
    const topic = customTopic || "mdrs_daily_rich_v2";
    const isCustomOverride = Boolean(title && body);

    let claimedSlot: PushSlot | null = null;
    let scheduledTargetMinute: number | null = null;
    let selectedSlot: PushSlot | null = requestedSlot ?? activeWindow?.slot ?? null;

    if (!isCustomOverride) {
      if (!activeWindow && !forceSend) {
        return new Response(
          JSON.stringify({
            sent: false,
            skipped: true,
            reason: "outside_window",
            istDate,
            istTime: formatIstMinute(istMinute),
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const targetSlot: PushSlot = requestedSlot ??
        (activeWindow ? activeWindow.slot : istMinute < 750 ? "morning" : "evening");
      selectedSlot = targetSlot;

      if (!forceSend && activeWindow) {
        const randomTarget = randomIntInclusive(activeWindow.pickMin, activeWindow.pickMax);
        const { error: upsertErr } = await supabase.from("daily_push_schedule").upsert(
          {
            push_date: istDate,
            slot: activeWindow.slot,
            target_minute_ist: randomTarget,
          },
          { onConflict: "push_date,slot", ignoreDuplicates: true },
        );
        if (upsertErr) throw upsertErr;

        const { data: sched, error: schedErr } = await supabase
          .from("daily_push_schedule")
          .select("push_date, slot, target_minute_ist, sent")
          .eq("push_date", istDate)
          .eq("slot", activeWindow.slot)
          .single();
        if (schedErr) throw schedErr;

        scheduledTargetMinute = sched.target_minute_ist;

        if (sched.sent) {
          return new Response(
            JSON.stringify({
              sent: false,
              skipped: true,
              reason: "already_sent_for_slot",
              istDate,
              slot: activeWindow.slot,
              istTime: formatIstMinute(istMinute),
              targetTime: formatIstMinute(sched.target_minute_ist),
            }),
            { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }

        if (istMinute < sched.target_minute_ist) {
          return new Response(
            JSON.stringify({
              sent: false,
              skipped: true,
              reason: "waiting_for_random_time",
              istDate,
              slot: activeWindow.slot,
              istTime: formatIstMinute(istMinute),
              targetTime: formatIstMinute(sched.target_minute_ist),
            }),
            { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }

        const { data: claimed, error: claimErr } = await supabase
          .from("daily_push_schedule")
          .update({ sent: true, sent_at: new Date().toISOString() })
          .eq("push_date", istDate)
          .eq("slot", activeWindow.slot)
          .eq("sent", false)
          .select("slot")
          .maybeSingle();
        if (claimErr) throw claimErr;

        if (!claimed) {
          return new Response(
            JSON.stringify({
              sent: false,
              skipped: true,
              reason: "already_claimed",
              istDate,
              slot: activeWindow.slot,
            }),
            { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }

        claimedSlot = activeWindow.slot;
        rollbackContext = { supabase, istDate, slot: activeWindow.slot };
      }

      const slotBounds = SLOT_WINDOWS.find((w) => w.slot === targetSlot)!;
      const referenceMinute = Math.min(
        Math.max(istMinute, slotBounds.windowStart),
        slotBounds.windowEnd,
      );

      const { data: matchedTemplates, error: tplErr } = await supabase
        .from("daily_notification_templates")
        .select("*")
        .eq("is_active", true)
        .eq("slot", targetSlot)
        .lte("min_minute_ist", referenceMinute)
        .gte("max_minute_ist", referenceMinute)
        .order("last_sent_at", { ascending: true, nullsFirst: true })
        .order("created_at", { ascending: true })
        .limit(1);

      if (tplErr) throw tplErr;

      let chosen = matchedTemplates?.[0];
      if (!chosen) {
        const { data: fallbackTemplates, error: fbErr } = await supabase
          .from("daily_notification_templates")
          .select("*")
          .eq("is_active", true)
          .eq("slot", targetSlot)
          .order("last_sent_at", { ascending: true, nullsFirst: true })
          .order("created_at", { ascending: true })
          .limit(1);
        if (fbErr) throw fbErr;
        chosen = fallbackTemplates?.[0];
      }

      if (chosen) {
        templateId = chosen.id;
        title = chosen.title;
        body = chosen.body;
        route = chosen.route ?? "day_at_mdrs";
      } else if (targetSlot === "morning") {
        title = "MDRS Morning Bell 🔔";
        body = "Missing those sleepy 9 AM benches & corridor laughs at MDRS Dorigudda ✨";
      } else {
        title = "5:00 PM Freedom Bell 🎉";
        body = "Books shut, evening ground calls — nothing beats sunset cricket with MDRS friends 🏏";
      }
    }

    const accessToken = await getFirebaseAccessToken(sa);
    const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;

    const buildRichDataPayload = (targetTopic: string) => ({
      message: {
        topic: targetTopic,
        data: {
          route,
          title,
          body,
          subText: "MDRS",
        },
        android: {
          priority: "HIGH",
        },
      },
    });

    const buildLegacyPayload = (targetTopic: string) => ({
      message: {
        topic: targetTopic,
        notification: {
          title,
          body,
        },
        data: {
          route,
          title,
          body,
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
          },
        },
      },
    });

    const postFcm = async (payload: Record<string, unknown>) => {
      const res = await fetch(fcmEndpoint, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(payload),
      });
      const json = await res.json().catch(() => ({}));
      return { ok: res.ok, status: res.status, json };
    };

    const primaryResult = await postFcm(
      customTopic && customTopic !== "mdrs_daily_rich_v2"
        ? buildLegacyPayload(customTopic)
        : buildRichDataPayload(topic),
    );

    // Keep 1.0.0+8 devices receiving notifications while 1.0.0+9 unsubscribes from mdrs_daily_all
    const legacyResult = !customTopic
      ? await postFcm(buildLegacyPayload("mdrs_daily_all"))
      : null;

    const sendOk = primaryResult.ok || Boolean(legacyResult?.ok);
    const fcmJson = legacyResult
      ? { rich_v2: primaryResult.json, legacy_all: legacyResult.json }
      : primaryResult.json;
    const status = sendOk ? "sent" : `error_${primaryResult.status}`;

    if (sendOk) {
      rollbackContext = null;
      if (templateId) {
        await supabase
          .from("daily_notification_templates")
          .update({ last_sent_at: new Date().toISOString() })
          .eq("id", templateId);
      }
      if (claimedSlot && templateId) {
        await supabase
          .from("daily_push_schedule")
          .update({ template_id: templateId })
          .eq("push_date", istDate)
          .eq("slot", claimedSlot);
      }
    } else if (rollbackContext) {
      await rollbackContext.supabase
        .from("daily_push_schedule")
        .update({ sent: false, sent_at: null })
        .eq("push_date", rollbackContext.istDate)
        .eq("slot", rollbackContext.slot);
      rollbackContext = null;
    }

    await supabase.from("notification_send_logs").insert({
      template_id: templateId,
      title,
      body,
      topic: legacyResult ? "mdrs_daily_rich_v2,mdrs_daily_all" : topic,
      status,
      provider_response: fcmJson,
    });

    return new Response(
      JSON.stringify({
        sent: sendOk,
        status,
        istDate,
        istTime: formatIstMinute(istMinute),
        slot: selectedSlot,
        targetTime: scheduledTargetMinute !== null ? formatIstMinute(scheduledTargetMinute) : null,
        title,
        body,
        route,
        topic: legacyResult ? "mdrs_daily_rich_v2,mdrs_daily_all" : topic,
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
        .eq("slot", rollbackContext.slot);
    }
    return new Response(JSON.stringify({ sent: false, error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
