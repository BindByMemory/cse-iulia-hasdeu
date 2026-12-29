# Dispatch announcement notifications

The function is deployed with JWT verification enabled. Configure these secrets in Supabase Dashboard → Edge Functions → Secrets before enabling external delivery:

- `VAPID_PRIVATE_KEY`: private Web Push VAPID key. Keep it only in Supabase secrets.
- `RESEND_API_KEY`: Resend API key (optional until email delivery is enabled).
- `EMAIL_FROM`: sender address on a domain verified with Resend (optional until email delivery is enabled).
- `APP_BASE_URL`: canonical CȘE Hub URL used in email links.

Supabase injects `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY`. Never add any service-role key or private VAPID key to Vercel, client code, or Git.

The public VAPID key is embedded in the app and dispatcher. Push delivery becomes active after `VAPID_PRIVATE_KEY` is added to Supabase secrets.
