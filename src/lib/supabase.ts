import { createClient } from "@supabase/supabase-js";

// Public legacy anon key for this Supabase project. Never put a service-role key in the browser.
const url = "https://rggsdzfjsnjbsekgyvwv.supabase.co";
const key = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJnZ3NkemZqc25qYnNla2d5dnd2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTcxMTA3MTMsImV4cCI6MjExMjY4NjcxM30._6ZYZWeus4TFL71rbPprFZ0N5fWbfOKn4zGm9Mbdkig";

export const supabase = createClient(url, key, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
});
