import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { sitePath } from "./site";

const supabaseUrl = import.meta.env.PUBLIC_SUPABASE_URL;
const supabaseKey = import.meta.env.PUBLIC_SUPABASE_ANON_KEY;

export const isSupabaseConfigured = Boolean(supabaseUrl && supabaseKey);
export const photoBucket = "post-photos";
export const documentBucket = "post-documents";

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
  return new URL(sitePath(`admin/${path}`), window.location.origin).toString();
}

