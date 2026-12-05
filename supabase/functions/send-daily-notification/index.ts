/**
 * Supabase Edge Function: send-daily-notification
 *
 * Sends an Instagram/WhatsApp-style high-priority FCM HTTP v1 push notification
 * to topic `mdrs_daily_all` every day at 11:00 AM IST (05:30 UTC) — or manually
 * with a custom `{ title, body, route }` JSON payload.
 *
 * Required Supabase Edge Function Secret:
 *   FIREBASE_SERVICE_ACCOUNT_JSON = full JSON text of your Firebase Service Account key
 *
 * Built-in Supabase env vars automatically available in Edge Functions:
 *   SUPABASE_URL
 *   SUPABASE_SERVICE_ROLE_KEY
 */

import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-cron-secret",
};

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

    let templateId: string | null = null;
    let title = String(customBody.title ?? "").trim();
    let body = String(customBody.body ?? "").trim();
    let route = String(customBody.route ?? "iconic_moments").trim() || "iconic_moments";
    const topic = String(customBody.topic ?? "mdrs_daily_all").trim() || "mdrs_daily_all";

    // Pick next least-recently-sent active template when not overridden
    if (!title || !body) {
      const { data: templates, error: tplErr } = await supabase
        .from("daily_notification_templates")
        .select("*")
        .eq("is_active", true)
        .order("last_sent_at", { ascending: true, nullsFirst: true })
        .order("created_at", { ascending: true })
        .limit(1);

      if (tplErr) throw tplErr;
      if (templates && templates.length > 0) {
        const chosen = templates[0];
        templateId = chosen.id;
        title = chosen.title;
        body = chosen.body;
        route = chosen.route ?? "iconic_moments";
      } else {
        title = "MDRS Morning Memories ✨";
        body = "Open MDRS to view today's school memories & iconic student moments!";
      }
    }

    const accessToken = await getFirebaseAccessToken(sa);
    const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;

    const fcmPayload = {
      message: {
        topic,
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
    const status = fcmRes.ok ? "sent" : `error_${fcmRes.status}`;

    if (fcmRes.ok && templateId) {
      await supabase
        .from("daily_notification_templates")
        .update({ last_sent_at: new Date().toISOString() })
        .eq("id", templateId);
    }

    await supabase.from("notification_send_logs").insert({
      template_id: templateId,
      title,
      body,
      topic,
      status,
      provider_response: fcmJson,
    });

    return new Response(
      JSON.stringify({
        sent: fcmRes.ok,
        status,
        title,
        body,
        route,
        topic,
        fcm: fcmJson,
      }),
      {
        status: fcmRes.ok ? 200 : 502,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (err) {
    return new Response(JSON.stringify({ sent: false, error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
