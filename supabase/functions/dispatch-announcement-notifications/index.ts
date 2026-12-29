import { createClient } from "npm:@supabase/supabase-js@2.90.0";
import webpush from "npm:web-push@3.6.7";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

const escapeHtml = (value: string) =>
  value.replace(/[&<>"']/g, character => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[character]!);

Deno.serve(async req => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  const authorization = req.headers.get("Authorization");
  if (!authorization) return json({ error: "Authentication required." }, 401);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return json({ error: "Supabase server configuration is incomplete." }, 500);
  }

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData.user) return json({ error: "Invalid session." }, 401);

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  let announcementId = "";
  try {
    const body = await req.json();
    announcementId = typeof body.announcement_id === "string" ? body.announcement_id : "";
  } catch {
    return json({ error: "Invalid JSON body." }, 400);
  }
  if (!/^[0-9a-f-]{36}$/i.test(announcementId)) {
    return json({ error: "Invalid announcement ID." }, 400);
  }

  const { data: actor, error: actorError } = await admin
    .from("profiles")
    .select("id,role,active")
    .eq("id", userData.user.id)
    .maybeSingle();
  if (actorError || !actor?.active || actor.role !== "bex") {
    return json({ error: "Only an active BEx member may dispatch announcement notifications." }, 403);
  }

  const { data: announcement, error: announcementError } = await admin
    .from("announcements")
    .select("id,title,body,created_by,notify_push,notify_email")
    .eq("id", announcementId)
    .maybeSingle();
  if (announcementError || !announcement) return json({ error: "Announcement not found." }, 404);

  if (!announcement.notify_push && !announcement.notify_email) {
    return json({ ok: true, message: "No external channels were selected." });
  }

  const { data: inboxRows, error: inboxError } = await admin
    .from("notifications")
    .select("id,recipient_id,title,body")
    .eq("announcement_id", announcementId);
  if (inboxError) return json({ error: "Could not load notification recipients." }, 500);
  if (!inboxRows?.length) return json({ ok: true, sent: 0, message: "No recipients matched this announcement." });

  const notificationIds = inboxRows.map(row => row.id);
  const { data: jobs, error: jobsError } = await admin
    .from("notification_deliveries")
    .select("id,notification_id,recipient_id,channel,status,attempts")
    .in("notification_id", notificationIds)
    .in("status", ["pending", "failed"])
    .order("created_at", { ascending: true })
    .limit(500);
  if (jobsError) return json({ error: "Could not load delivery jobs." }, 500);

  const vapidPublic = Deno.env.get("VAPID_PUBLIC_KEY") || "BKBtSuXzK5DYsl9kC_kwOGBE033hcKHp4COP7gAcB4CTTSzLYcpT6k70VaA99fkSHEhZrMjkENjPTcJTIQ_tyfE";
  const vapidPrivate = Deno.env.get("VAPID_PRIVATE_KEY");
  const vapidSubject = Deno.env.get("VAPID_SUBJECT") || "https://cse-iulia-hasdeu.vercel.app";
  const resendKey = Deno.env.get("RESEND_API_KEY");
  const emailFrom = Deno.env.get("EMAIL_FROM");
  const appBaseUrl = Deno.env.get("APP_BASE_URL") || "https://cse-iulia-hasdeu.vercel.app";
  const needsPush = jobs?.some(job => job.channel === "push") ?? false;
  const needsEmail = jobs?.some(job => job.channel === "email") ?? false;
  const missing: string[] = [];
  if (needsPush && !vapidPrivate) missing.push("VAPID_PRIVATE_KEY");
  if (needsEmail && (!resendKey || !emailFrom)) missing.push("RESEND_API_KEY, EMAIL_FROM");

  if (needsPush && vapidPublic && vapidPrivate && vapidSubject) {
    webpush.setVapidDetails(vapidSubject, vapidPublic, vapidPrivate);
  }

  const byId = new Map(inboxRows.map(row => [row.id, row]));
  const summary = { pushSent: 0, pushSkipped: 0, emailSent: 0, emailSkipped: 0, failed: 0 };

  for (const job of jobs || []) {
    const notification = byId.get(job.notification_id);
    if (!notification) continue;

    if (job.channel === "push") {
      if (!vapidPublic || !vapidPrivate || !vapidSubject) continue;
      const { data: subscriptions, error: subscriptionsError } = await admin
        .from("push_subscriptions")
        .select("id,endpoint,p256dh,auth")
        .eq("user_id", job.recipient_id);
      if (subscriptionsError) {
        await admin.from("notification_deliveries").update({
          status: "failed", attempts: job.attempts + 1, last_error: "Could not read push subscriptions.",
        }).eq("id", job.id);
        summary.failed++;
        continue;
      }
      if (!subscriptions?.length) {
        await admin.from("notification_deliveries").update({
          status: "skipped", attempts: job.attempts + 1, last_error: "No active push subscription.",
        }).eq("id", job.id);
        summary.pushSkipped++;
        continue;
      }

      let delivered = 0;
      const failures: string[] = [];
      for (const subscription of subscriptions) {
        try {
          await webpush.sendNotification(
            { endpoint: subscription.endpoint, keys: { p256dh: subscription.p256dh, auth: subscription.auth } },
            JSON.stringify({
              title: notification.title,
              body: notification.body.slice(0, 180),
              tag: "cse-announcement-" + announcementId,
            }),
            { TTL: 60 },
          );
          delivered++;
        } catch (error) {
          const statusCode = Number((error as { statusCode?: number }).statusCode || 0);
          if (statusCode === 404 || statusCode === 410) {
            await admin.from("push_subscriptions").delete().eq("id", subscription.id);
          }
          failures.push(statusCode ? "Push service returned " + statusCode : "Push delivery failed.");
        }
      }
      await admin.from("notification_deliveries").update({
        status: delivered ? "sent" : "failed",
        attempts: job.attempts + 1,
        last_error: delivered ? null : failures.slice(0, 3).join(" "),
        delivered_at: delivered ? new Date().toISOString() : null,
      }).eq("id", job.id);
      if (delivered) summary.pushSent++;
      else summary.failed++;
    }

    if (job.channel === "email") {
      if (!resendKey || !emailFrom) continue;
      const { data: recipientData, error: recipientError } = await admin.auth.admin.getUserById(job.recipient_id);
      const recipientEmail = recipientData?.user?.email;
      if (recipientError || !recipientEmail) {
        await admin.from("notification_deliveries").update({
          status: "skipped", attempts: job.attempts + 1, last_error: "Recipient has no usable account email.",
        }).eq("id", job.id);
        summary.emailSkipped++;
        continue;
      }
      const response = await fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: { Authorization: "Bearer " + resendKey, "Content-Type": "application/json", "Idempotency-Key": "cse-notification-" + job.id },
        body: JSON.stringify({
          from: emailFrom,
          to: [recipientEmail],
          subject: "[CȘE Hub] " + notification.title,
          html: "<div style=\"font-family:Arial,sans-serif;max-width:620px;margin:auto;color:#35242a\"><p style=\"color:#761b35;font-weight:700\">CȘE · Iulia Hașdeu</p><h2>" +
            escapeHtml(notification.title) + "</h2><p style=\"line-height:1.6\">" +
            escapeHtml(notification.body).replace(/\n/g, "<br>") +
            "</p><p><a href=\"" + escapeHtml(appBaseUrl) + "\" style=\"color:#761b35\">Deschide CȘE Hub</a></p></div>",
        }),
      });
      if (response.ok) {
        await admin.from("notification_deliveries").update({
          status: "sent", attempts: job.attempts + 1, last_error: null, delivered_at: new Date().toISOString(),
        }).eq("id", job.id);
        summary.emailSent++;
      } else {
        const responseText = await response.text();
        await admin.from("notification_deliveries").update({
          status: "failed", attempts: job.attempts + 1,
          last_error: "Email provider returned " + response.status + ": " + responseText.slice(0, 300),
        }).eq("id", job.id);
        summary.failed++;
      }
    }
  }

  const responseStatus = missing.length ? 503 : summary.failed ? 502 : 200;
  return json({ ok: responseStatus === 200, summary, pending_configuration: missing }, responseStatus);
});
