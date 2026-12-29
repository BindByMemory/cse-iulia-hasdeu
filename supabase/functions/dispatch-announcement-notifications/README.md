# Dispatch announcement notifications

The function is deployed with JWT verification enabled. Configure these secrets in Supabase Dashboard → Edge Functions → Secrets before enabling external delivery:

- `VAPID_PUBLIC_KEY`: public Web Push VAPID key (must match `VITE_VAPID_PUBLIC_KEY` in Vercel).
- `VAPID_PRIVATE_KEY`: private Web Push VAPID key. Keep it only in Supabase secrets.
- `VAPID_SUBJECT`: contact URI for the VAPID application, e.g. the app's HTTPS URL.
- `RESEND_API_KEY`: Resend API key (optional until email delivery is enabled).
- `EMAIL_FROM`: sender address on a domain verified with Resend (optional until email delivery is enabled).
- `APP_BASE_URL`: canonical CȘE Hub URL used in email links.

Supabase injects `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY`. Never add any service-role key or private VAPID key to Vercel, client code, or Git.

The app's push subscription control remains unavailable until `VITE_VAPID_PUBLIC_KEY` is configured in Vercel and the matching VAPID secrets are configured in Supabase.
