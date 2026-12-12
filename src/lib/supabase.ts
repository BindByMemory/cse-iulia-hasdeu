import { createClient } from "@supabase/supabase-js";

// These are the project's public client credentials. Never place a service-role key here.
const url = "https://rggsdzfjsnjbsekgyvwv.supabase.co";
const key = "sb_publishable_a3k8p9vsDirrsSKGtF0ikw_TK1cECq";

export const supabase = createClient(url, key, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
});
