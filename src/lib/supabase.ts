import { createClient, type SupabaseClient } from "@supabase/supabase-js";

const supabaseUrl = import.meta.env.PUBLIC_SUPABASE_URL;
const supabaseKey = import.meta.env.PUBLIC_SUPABASE_ANON_KEY;

export const isSupabaseConfigured = Boolean(supabaseUrl && supabaseKey);
export const photoBucket = "post-photos";

let client: SupabaseClient | undefined;

export function getSupabaseClient(): SupabaseClient | null {
  if (!supabaseUrl || !supabaseKey) return null;

  client ??= createClient(supabaseUrl, supabaseKey, {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true,
    },
  });

  return client;
}

export function adminUrl(path = ""): string {
  const basePath = import.meta.env.BASE_URL.replace(/\/+$/, "");
  const adminPath = path.replace(/^\/+/, "");
  return new URL(`${basePath}/admin/${adminPath}`, window.location.origin).toString();
}

