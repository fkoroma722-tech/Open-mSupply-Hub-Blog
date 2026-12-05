// Connect the site to your Supabase project.
// Find both values in Supabase: Project Settings > API (or Data API).
// The anon (public) key is meant to be public; the access rules in supabase/setup.sql protect the data.
// Never put the service_role key here.
window.HUB_CONFIG = {
  supabaseUrl: "https://YOUR-PROJECT-ID.supabase.co",
  supabaseAnonKey: "YOUR-ANON-KEY"
};
